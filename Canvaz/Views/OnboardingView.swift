// Canvaz/Views/OnboardingView.swift
import SwiftUI
import AppKit

struct OnboardingView: View {
    let onContinue: () -> Void

    @State private var isSpotifyInstalled: Bool = OnboardingView.checkSpotifyInstalled()

    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "drop.fill")
                .font(.system(size: 40))
                .foregroundStyle(.white)
                .shadow(color: .white.opacity(0.35), radius: 12)

            VStack(spacing: 6) {
                Text("Welcome to Droplet")
                    .font(.system(size: 22, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                Text("A tiny menu bar player for Spotify.")
                    .font(.system(size: 13))
                    .foregroundStyle(.white.opacity(0.6))
                    .multilineTextAlignment(.center)
            }

            spotifyStatusRow

            Button(action: onContinue) {
                Text("Get Started")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.black)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(Color.white, in: Capsule())
            }
            .buttonStyle(.plain)
        }
        .padding(28)
        .frame(width: 340)
        .background(Color.black)
        .clipShape(RoundedRectangle(cornerRadius: 18))
        .overlay(
            RoundedRectangle(cornerRadius: 18)
                .stroke(Color.white.opacity(0.12), lineWidth: 1)
        )
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.didBecomeKeyNotification)) { _ in
            // Re-check in case the user installed Spotify while this window was in the background.
            isSpotifyInstalled = Self.checkSpotifyInstalled()
        }
    }

    private var spotifyStatusRow: some View {
        HStack(spacing: 10) {
            Image(systemName: isSpotifyInstalled ? "checkmark.circle.fill" : "xmark.circle.fill")
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(isSpotifyInstalled ? Color.green : Color.red)
                .contentTransition(.symbolEffect(.replace))

            VStack(alignment: .leading, spacing: 1) {
                Text(isSpotifyInstalled ? "Spotify is installed" : "Spotify is not installed")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(.white)
                if !isSpotifyInstalled {
                    Text("Please download the Spotify app to use Droplet.")
                        .font(.system(size: 11))
                        .foregroundStyle(.white.opacity(0.55))
                }
            }

            Spacer(minLength: 8)

            if !isSpotifyInstalled {
                Button {
                    if let url = URL(string: "https://www.spotify.com/download") {
                        NSWorkspace.shared.open(url)
                    }
                } label: {
                    Text("Download")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(Color.white.opacity(0.15), in: Capsule())
                }
                .buttonStyle(.plain)
            }
        }
        .animation(.spring(response: 0.3, dampingFraction: 0.7), value: isSpotifyInstalled)
        .padding(12)
        .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 12))
    }

    static func checkSpotifyInstalled() -> Bool {
        NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.spotify.client") != nil
    }
}
