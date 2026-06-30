// Canvaz/Views/CompactPlayerView.swift
import SwiftUI

@MainActor
struct CompactPlayerView: View {
    let state: PlayerState
    let bridge: SpotifyAppleScriptBridge

    var body: some View {
        ZStack {
            // Background: Canvas video or album art
            CanvasPlayerView(canvasURL: state.canvasURL, artworkURL: state.artworkURL)
                .opacity(0.85)

            // Frosted glass panel
            RoundedRectangle(cornerRadius: 16)
                .fill(.ultraThinMaterial)
                .padding(.horizontal, 16)
                .padding(.vertical, 16)
                .overlay(alignment: .center) {
                    panelContent
                        .padding(.horizontal, 28)
                        .padding(.vertical, 20)
                }
        }
        .frame(width: 320, height: 420)
        .background(.black)
        .clipShape(RoundedRectangle(cornerRadius: 0))
    }

    private var panelContent: some View {
        VStack(spacing: 12) {
            TrackInfoView(state: state)
            ControlsView(state: state, bridge: bridge, compact: true)
            HStack {
                Spacer()
                expandButton
            }
        }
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
