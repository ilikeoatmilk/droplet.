// Canvaz/Views/PopoverView.swift
import SwiftUI

@MainActor
struct PopoverView: View {
    let state: PlayerState
    let bridge: SpotifyAppleScriptBridge

    var body: some View {
        Group {
            if !state.isSpotifyRunning {
                notRunningView
            } else if state.isExpanded {
                CinematicPlayerView(state: state, bridge: bridge)
            } else {
                CompactPlayerView(state: state, bridge: bridge)
            }
        }
        .animation(.spring(response: 0.4, dampingFraction: 0.82), value: state.isExpanded)
        .animation(.easeOut(duration: 0.3), value: state.isSpotifyRunning)
    }

    private var notRunningView: some View {
        VStack(spacing: 12) {
            Image(systemName: "music.note")
                .font(.system(size: 40))
                .foregroundStyle(.white.opacity(0.4))
            Text("Open Spotify to get started")
                .font(.system(size: 13, design: .rounded))
                .foregroundStyle(.white.opacity(0.5))
        }
        .frame(width: 320, height: 420)
        .background(.black)
    }
}
