// Canvaz/Views/CompactPlayerView.swift
import SwiftUI

@MainActor
struct CompactPlayerView: View {
    let state: PlayerState
    let bridge: SpotifyAppleScriptBridge

    var body: some View {
        ZStack {
            // Background: album art, full-bleed
            CanvasPlayerView(canvasURL: state.canvasURL, artworkURL: state.artworkURL)

            // Colored gradient scrim — palette-tinted, darkens toward controls
            LinearGradient(
                colors: [
                    .clear,
                    state.secondaryColor.opacity(0.45),
                    state.secondaryColor.opacity(0.9)
                ],
                startPoint: UnitPoint(x: 0.5, y: 0.22),
                endPoint: .bottom
            )
            .blendMode(.multiply)

            LinearGradient(
                colors: [.clear, .black.opacity(0.5)],
                startPoint: UnitPoint(x: 0.5, y: 0.38),
                endPoint: .bottom
            )

            // Content pinned to bottom
            VStack(spacing: 0) {
                Spacer()
                VStack(spacing: 10) {
                    TrackInfoView(state: state)
                    ControlsView(state: state, bridge: bridge, compact: true)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 20)
            }
        }
        .frame(width: 320, height: 444)
        .background(.black)
        .clipShape(RoundedRectangle(cornerRadius: 0))
    }
}
