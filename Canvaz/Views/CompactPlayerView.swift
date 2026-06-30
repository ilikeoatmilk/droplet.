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
                .shadow(color: .black.opacity(0.4), radius: 2)
                .frame(width: 32, height: 32)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
