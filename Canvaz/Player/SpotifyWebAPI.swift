// Canvaz/Player/SpotifyWebAPI.swift
import AuthenticationServices
import CryptoKit
import Foundation

@MainActor
final class SpotifyWebAPI: NSObject {
    // Set this to your Spotify Developer Dashboard client ID
    static let clientID = "e68745201c3549899a15dddc38140a78"
    private static let redirectURI = "canvaz://callback"
    private static let scopes = "user-read-playback-state user-modify-playback-state user-read-currently-playing user-library-read"

    private let accessTokenKey = "spotify.access_token"
    private let refreshTokenKey = "spotify.refresh_token"
    private let expiryKey = "spotify.token_expiry"

    private var presentationAnchorWindow: ASPresentationAnchor?
    private var authSession: ASWebAuthenticationSession?  // must be retained for duration of auth

    var accessToken: String? {
        get async {
            if let expiry = tokenExpiry, expiry > Date() {
                return try? KeychainHelper.load(accessTokenKey) ?? nil
            }
            return try? await refreshAccessToken()
        }
    }

    private var tokenExpiry: Date? {
        guard let str = try? KeychainHelper.load(expiryKey),
              let interval = Double(str) else { return nil }
        return Date(timeIntervalSince1970: interval)
    }

    func isAuthenticated() -> Bool {
        (try? KeychainHelper.load(accessTokenKey)) != nil
    }

    // MARK: - OAuth2 PKCE

    func authenticate(presentationAnchor: ASPresentationAnchor) async throws {
        self.presentationAnchorWindow = presentationAnchor
        let verifier = makeCodeVerifier()
        let challenge = makeCodeChallenge(from: verifier)

        var components = URLComponents(string: "https://accounts.spotify.com/authorize")!
        components.queryItems = [
            .init(name: "client_id", value: Self.clientID),
            .init(name: "response_type", value: "code"),
            .init(name: "redirect_uri", value: Self.redirectURI),
            .init(name: "scope", value: Self.scopes),
            .init(name: "code_challenge_method", value: "S256"),
            .init(name: "code_challenge", value: challenge)
        ]

        let callbackURL = try await withCheckedThrowingContinuation { (cont: CheckedContinuation<URL, Error>) in
            let session = ASWebAuthenticationSession(
                url: components.url!,
                callbackURLScheme: "canvaz"
            ) { [weak self] url, error in
                self?.authSession = nil
                if let error {
                    cont.resume(throwing: error)
                } else if let url {
                    cont.resume(returning: url)
                } else {
                    cont.resume(throwing: URLError(.unknown))
                }
            }
            session.presentationContextProvider = self
            // true = skip the "canvaz.app wants to use..." permission sheet.
            // That sheet requires a real visible window; menu bar apps don't have one.
            session.prefersEphemeralWebBrowserSession = true
            authSession = session  // retain so ARC doesn't release it mid-auth
            session.start()
        }

        guard let code = URLComponents(url: callbackURL, resolvingAgainstBaseURL: false)?
            .queryItems?.first(where: { $0.name == "code" })?.value
        else { throw URLError(.badServerResponse) }

        try await exchangeCode(code, verifier: verifier)
    }

    // MARK: - Token Exchange

    private func exchangeCode(_ code: String, verifier: String) async throws {
        var request = URLRequest(url: URL(string: "https://accounts.spotify.com/api/token")!)
        request.httpMethod = "POST"
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        let body = [
            "grant_type": "authorization_code",
            "code": code,
            "redirect_uri": Self.redirectURI,
            "client_id": Self.clientID,
            "code_verifier": verifier
        ]
        request.httpBody = body.map { "\($0.key)=\($0.value)" }.joined(separator: "&").data(using: .utf8)

        let (data, _) = try await URLSession.shared.data(for: request)
        try storeTokens(from: data)
    }

    @discardableResult
    private func refreshAccessToken() async throws -> String? {
        guard let refreshToken = try? KeychainHelper.load(refreshTokenKey) else { return nil }
        var request = URLRequest(url: URL(string: "https://accounts.spotify.com/api/token")!)
        request.httpMethod = "POST"
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        let body = [
            "grant_type": "refresh_token",
            "refresh_token": refreshToken,
            "client_id": Self.clientID
        ]
        request.httpBody = body.map { "\($0.key)=\($0.value)" }.joined(separator: "&").data(using: .utf8)
        let (data, _) = try await URLSession.shared.data(for: request)
        return try storeTokens(from: data)
    }

    @discardableResult
    private func storeTokens(from data: Data) throws -> String {
        struct TokenResponse: Decodable {
            let access_token: String
            let refresh_token: String?
            let expires_in: Int
        }
        let response = try JSONDecoder().decode(TokenResponse.self, from: data)
        try KeychainHelper.save(accessTokenKey, value: response.access_token)
        if let refresh = response.refresh_token {
            try KeychainHelper.save(refreshTokenKey, value: refresh)
        }
        let expiry = Date().addingTimeInterval(TimeInterval(response.expires_in - 60))
        try KeychainHelper.save(expiryKey, value: String(expiry.timeIntervalSince1970))
        return response.access_token
    }

    // MARK: - PKCE Helpers

    private func makeCodeVerifier() -> String {
        var bytes = [UInt8](repeating: 0, count: 64)
        _ = SecRandomCopyBytes(kSecRandomDefault, bytes.count, &bytes)
        return Data(bytes).base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
            .prefix(128).description
    }

    private func makeCodeChallenge(from verifier: String) -> String {
        let data = Data(verifier.utf8)
        let hash = SHA256.hash(data: data)
        return Data(hash).base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }
}

extension SpotifyWebAPI: ASWebAuthenticationPresentationContextProviding {
    func presentationAnchor(for session: ASWebAuthenticationSession) -> ASPresentationAnchor {
        presentationAnchorWindow ?? NSApplication.shared.windows.first ?? ASPresentationAnchor()
    }
}
