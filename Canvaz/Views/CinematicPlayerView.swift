// Canvaz/Views/CinematicPlayerView.swift
import SwiftUI

@MainActor
struct CinematicPlayerView: View {
    let state: PlayerState
    let bridge: SpotifyAppleScriptBridge

    var body: some View {
        ZStack(alignment: .bottom) {
            // Full-bleed background
            CanvasPlayerView(canvasURL: state.canvasURL, artworkURL: state.artworkURL)

            // Colored gradient scrim — tinted from extracted palette, always dark enough for white text
            LinearGradient(
                colors: [
                    .clear,
                    state.secondaryColor.opacity(0.55),
                    state.secondaryColor.opacity(0.92)
                ],
                startPoint: UnitPoint(x: 0.5, y: 0.18),
                endPoint: .bottom
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            // Blend with black so even light palettes stay dark at bottom
            .blendMode(.multiply)

            // Pure black base at the very bottom for guaranteed contrast
            LinearGradient(
                colors: [.clear, .black.opacity(0.55)],
                startPoint: UnitPoint(x: 0.5, y: 0.45),
                endPoint: .bottom
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            // Content
            VStack(alignment: .leading, spacing: 18) {
                TrackInfoView(state: state, titleSize: 28, artistSize: 15)
                ControlsView(state: state, bridge: bridge, compact: false)
                HStack {
                    Spacer()
                    collapseButton
                }
            }
            .padding(.horizontal, 28)
            .padding(.bottom, 28)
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
                .shadow(color: .black.opacity(0.4), radius: 2)
                .frame(width: 32, height: 32)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
