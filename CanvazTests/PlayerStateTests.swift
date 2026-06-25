// CanvazTests/PlayerStateTests.swift
import Testing
@testable import Canvaz

@Suite("PlayerState")
@MainActor
struct PlayerStateTests {
    @Test func defaultsToNotPlaying() {
        let state = PlayerState()
        #expect(state.isPlaying == false)
        #expect(state.trackName == "")
        #expect(state.progress == 0.0)
        #expect(state.canvasURL == nil)
        #expect(state.isExpanded == false)
    }

    @Test func spotifyNotRunningShowsNoTrack() {
        let state = PlayerState()
        state.markSpotifyNotRunning()
        #expect(state.trackName == "")
        #expect(state.isPlaying == false)
        #expect(state.artworkURL == nil)
    }
}
