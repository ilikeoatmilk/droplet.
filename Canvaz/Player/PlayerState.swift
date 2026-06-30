// Canvaz/Player/PlayerState.swift
import SwiftUI

@Observable
@MainActor
final class PlayerState {
    var trackName: String = ""
    var artistName: String = ""
    var albumName: String = ""
    var trackURI: String = ""          // "spotify:track:XXXX"
    var artworkURL: URL? = nil
    var canvasURL: URL? = nil
    var accentColor: Color = .white
    var secondaryColor: Color = Color(white: 0.15)
    var isPlaying: Bool = false
    var progress: Double = 0.0        // 0.0–1.0
    var duration: TimeInterval = 0
    var volume: Double = 0.5
    var isLiked: Bool = false
    var isExpanded: Bool = false {
        didSet {
            NotificationCenter.default.post(
                name: Notification.Name("CanvazExpandedDidChange"),
                object: nil
            )
        }
    }
    var isSpotifyRunning: Bool = false

    func markSpotifyNotRunning() {
        trackName = ""
        artistName = ""
        albumName = ""
        trackURI = ""
        artworkURL = nil
        canvasURL = nil
        isPlaying = false
        progress = 0.0
        duration = 0
        isSpotifyRunning = false
    }
}
