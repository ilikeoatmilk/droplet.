// Canvaz/Views/CompactPlayerView.swift
import SwiftUI

@MainActor
struct CompactPlayerView: View {
    let state: PlayerState
    let bridge: SpotifyAppleScriptBridge

    var body: some View {
        ZStack {
            // Background: canvas video or album art, full-bleed, no blur so artwork is visible
            CanvasPlayerView(canvasURL: state.canvasURL, artworkURL: state.artworkURL)

            // Gradient scrim: clear at top so artwork shows, dark at bottom for controls
            LinearGradient(
                colors: [
                    .black.opacity(0.05),
                    .black.opacity(0.35),
                    .black.opacity(0.82)
                ],
                startPoint: UnitPoint(x: 0.5, y: 0.25),
                endPoint: .bottom
            )

            // Content pinned to bottom
            VStack(spacing: 0) {
                Spacer()
                VStack(spacing: 10) {
                    TrackInfoView(state: state)
                    ControlsView(state: state, bridge: bridge, compact: true)
                    HStack {
                        Spacer()
                        expandButton
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 20)
            }
        }
        .frame(width: 320, height: 420)
        .background(.black)
        .clipShape(RoundedRectangle(cornerRadius: 0))
    }

    private var expandButton: some View {
        Button {
            withAnimation(.spring(response: 0.4, dampingFraction: 0.82)) {
                state.isExpanded = true
            }
        } label: {
            Image(systemName: "arrow.up.left.and.arrow.down.right")
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(.white.opacity(0.7))
                .frame(width: 32, height: 32)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
