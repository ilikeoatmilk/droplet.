// Canvaz/Views/CinematicPlayerView.swift
import SwiftUI

@MainActor
struct CinematicPlayerView: View {
    let state: PlayerState
    let bridge: SpotifyAppleScriptBridge

    var body: some View {
        ZStack(alignment: .bottom) {
            // Full-bleed Canvas video
            CanvasPlayerView(canvasURL: state.canvasURL, artworkURL: state.artworkURL)

            // Bottom gradient scrim
            LinearGradient(
                colors: [.clear, state.secondaryColor.opacity(0.95)],
                startPoint: .top,
                endPoint: .bottom
            )
            .frame(height: 420)

            // Content
            VStack(alignment: .leading, spacing: 16) {
                TrackInfoView(state: state, titleSize: 28, artistSize: 15)
                ControlsView(state: state, bridge: bridge, compact: false)
                HStack {
                    Spacer()
                    collapseButton
                }
            }
            .padding(.horizontal, 28)
            .padding(.bottom, 24)
        }
        .frame(width: 600, height: 700)
        .background(.black)
        .clipShape(RoundedRectangle(cornerRadius: 0))
    }

    private var collapseButton: some View {
        Button {
            withAnimation(.spring(response: 0.4, dampingFraction: 0.82)) {
                state.isExpanded = false
            }
        } label: {
            Image(systemName: "arrow.down.right.and.arrow.up.left")
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(.white.opacity(0.7))
                .frame(width: 32, height: 32)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
