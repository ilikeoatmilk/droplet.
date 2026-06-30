// Canvaz/Player/SpotifyAppleScriptBridge.swift
import AppKit

@MainActor
final class SpotifyAppleScriptBridge {
    private weak var state: PlayerState?
    private var timer: Timer?

    init(state: PlayerState) {
        self.state = state
    }

    func startPolling() {
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.poll() }
        }
        poll()
    }

    func stopPolling() {
        timer?.invalidate()
        timer = nil
    }

    // MARK: - Commands

    func play() { run("tell application \"Spotify\" to play") }
    func pause() { run("tell application \"Spotify\" to pause") }
    func nextTrack() { run("tell application \"Spotify\" to next track") }
    func previousTrack() { run("tell application \"Spotify\" to previous track") }

    func setVolume(_ volume: Double) {
        let v = Int(volume * 100)
        run("tell application \"Spotify\" to set sound volume to \(v)")
    }

    func seek(to position: TimeInterval) {
        run("tell application \"Spotify\" to set player position to \(position)")
    }

    // MARK: - Private

    private func poll() {
        guard let state else { return }

        guard isSpotifyRunning() else {
            state.markSpotifyNotRunning()
            return
        }

        let script = """
        tell application "Spotify"
            set tName to name of current track
            set tArtist to artist of current track
            set tAlbum to album of current track
            set tDuration to duration of current track
            set tPosition to player position
            set tState to player state
            set tURI to id of current track
            set tArt to artwork url of current track
            return tName & "|||" & tArtist & "|||" & tAlbum & "|||" & tDuration & "|||" & tPosition & "|||" & tState & "|||" & tURI & "|||" & tArt
        end tell
        """

        guard let result = runReturning(script) else { return }
        let parts = result.components(separatedBy: "|||")
        guard parts.count >= 8 else { return }

        let newURI = parts[6]
        let trackChanged = newURI != state.trackURI

        state.isSpotifyRunning = true
        state.trackName = parts[0]
        state.artistName = parts[1]
        state.albumName = parts[2]
        state.duration = (Double(parts[3]) ?? 0) / 1000.0  // AppleScript returns ms
        state.progress = (Double(parts[4]) ?? 0) / max(state.duration, 1)
        state.isPlaying = parts[5] == "playing"
        state.trackURI = newURI
        if let artURL = URL(string: parts[7]) {
            state.artworkURL = artURL
        }

        // Notify track change for Canvas refresh — post via NotificationCenter
        if trackChanged {
            NotificationCenter.default.post(
                name: .spotifyTrackDidChange,
                object: newURI
            )
        }
    }

    private func isSpotifyRunning() -> Bool {
        NSWorkspace.shared.runningApplications
            .contains { $0.bundleIdentifier == "com.spotify.client" }
    }

    @discardableResult
    private func run(_ source: String) -> Bool {
        var error: NSDictionary?
        let script = NSAppleScript(source: source)
        script?.executeAndReturnError(&error)
        return error == nil
    }

    private func runReturning(_ source: String) -> String? {
        var error: NSDictionary?
        let script = NSAppleScript(source: source)
        let descriptor = script?.executeAndReturnError(&error)
        guard error == nil else { return nil }
        return descriptor?.stringValue
    }
}

extension Notification.Name {
    static let spotifyTrackDidChange = Notification.Name("SpotifyTrackDidChange")
}
