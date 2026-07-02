import AppKit

@MainActor
final class SpotifyAppleScriptBridge {
    private weak var state: PlayerState?
    private var timer: Timer?

    private let scriptQueue = DispatchQueue(label: "com.aiden.canvaz.applescript", qos: .utility)

    private nonisolated(unsafe) let pollScript = NSAppleScript(source: """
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
    """)
    private nonisolated(unsafe) let playScript = NSAppleScript(source: #"tell application "Spotify" to play"#)
    private nonisolated(unsafe) let pauseScript = NSAppleScript(source: #"tell application "Spotify" to pause"#)
    private nonisolated(unsafe) let nextScript = NSAppleScript(source: #"tell application "Spotify" to next track"#)
    private nonisolated(unsafe) let previousScript = NSAppleScript(source: #"tell application "Spotify" to previous track"#)

    init(state: PlayerState) {
        self.state = state
    }

    func startPolling() {
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            Task { @MainActor in await self?.poll() }
        }
        Task { @MainActor in await poll() }
    }

    func stopPolling() {
        timer?.invalidate()
        timer = nil
    }

    func play() { run(playScript) }
    func pause() { run(pauseScript) }
    func nextTrack() { run(nextScript) }
    func previousTrack() { run(previousScript) }

    func setVolume(_ volume: Double) {
        let v = Int(volume * 100)
        run(NSAppleScript(source: "tell application \"Spotify\" to set sound volume to \(v)"))
    }

    func seek(to position: TimeInterval) {
        run(NSAppleScript(source: "tell application \"Spotify\" to set player position to \(position)"))
    }

    private func poll() async {
        guard let state else { return }

        guard isSpotifyRunning() else {
            state.markSpotifyNotRunning()
            return
        }

        guard let result = await runReturning(pollScript) else { return }
        let parts = result.components(separatedBy: "|||")
        guard parts.count >= 8 else { return }

        let newURI = parts[6]
        let trackChanged = newURI != state.trackURI
        let newDuration = (Double(parts[3]) ?? 0) / 1000.0
        let newProgress = (Double(parts[4]) ?? 0) / max(newDuration, 1)
        let newIsPlaying = parts[5] == "playing"

        if !state.isSpotifyRunning { state.isSpotifyRunning = true }
        if state.trackName != parts[0] { state.trackName = parts[0] }
        if state.artistName != parts[1] { state.artistName = parts[1] }
        if state.albumName != parts[2] { state.albumName = parts[2] }
        if state.duration != newDuration { state.duration = newDuration }
        if state.progress != newProgress { state.progress = newProgress }
        if state.isPlaying != newIsPlaying { state.isPlaying = newIsPlaying }
        if state.trackURI != newURI { state.trackURI = newURI }
        if let artURL = URL(string: parts[7]), state.artworkURL != artURL {
            state.artworkURL = artURL
        }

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
    private func run(_ script: NSAppleScript?) -> Bool {
        guard let script else { return false }
        let box = UncheckedBox(script)
        scriptQueue.async {
            var error: NSDictionary?
            box.value.executeAndReturnError(&error)
        }
        return true
    }

    private func runReturning(_ script: NSAppleScript?) async -> String? {
        guard let script else { return nil }
        let box = UncheckedBox(script)
        return await withCheckedContinuation { continuation in
            scriptQueue.async {
                var error: NSDictionary?
                let descriptor = box.value.executeAndReturnError(&error)
                continuation.resume(returning: error == nil ? descriptor.stringValue : nil)
            }
        }
    }
}

private struct UncheckedBox<T>: @unchecked Sendable {
    let value: T
    init(_ value: T) { self.value = value }
}

extension Notification.Name {
    static let spotifyTrackDidChange = Notification.Name("SpotifyTrackDidChange")
}
