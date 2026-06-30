// Canvaz/Views/ControlsView.swift
import SwiftUI

@MainActor
struct ControlsView: View {
    let state: PlayerState
    let bridge: SpotifyAppleScriptBridge
    var compact: Bool = true

    var body: some View {
        VStack(spacing: compact ? 8 : 12) {
            scrubBar
            buttonsRow
            if !compact { volumeRow }
        }
    }

    // MARK: - Scrub bar

    private var scrubBar: some View {
        VStack(spacing: 4) {
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(.white.opacity(0.15))
                        .frame(height: compact ? 3 : 4)
                    Capsule()
                        .fill(state.accentColor)
                        .frame(width: geo.size.width * state.progress, height: compact ? 3 : 4)
                }
                .gesture(DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        let ratio = max(0, min(1, value.location.x / geo.size.width))
                        let position = ratio * state.duration
                        bridge.seek(to: position)
                    })
            }
            .frame(height: compact ? 3 : 4)

            if !compact {
                HStack {
                    Text(formatTime(state.progress * state.duration))
                    Spacer()
                    Text(formatTime(state.duration))
                }
                .font(.system(size: 11))
                .foregroundStyle(.white.opacity(0.5))
            }
        }
    }

    // MARK: - Buttons

    private var buttonsRow: some View {
        HStack(spacing: compact ? 20 : 32) {
            controlButton("backward.end.fill") { bridge.previousTrack() }
            controlButton(state.isPlaying ? "pause.fill" : "play.fill", size: compact ? 22 : 28) {
                state.isPlaying ? bridge.pause() : bridge.play()
            }
            controlButton("forward.end.fill") { bridge.nextTrack() }
        }
    }

    // MARK: - Volume

    private var volumeRow: some View {
        HStack(spacing: 8) {
            Image(systemName: "speaker.fill")
                .font(.system(size: 11))
                .foregroundStyle(.white.opacity(0.5))
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(.white.opacity(0.15)).frame(height: 3)
                    Capsule().fill(state.accentColor).frame(width: geo.size.width * state.volume, height: 3)
                }
                .gesture(DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        let v = max(0, min(1, value.location.x / geo.size.width))
                        state.volume = v
                        bridge.setVolume(v)
                    })
            }
            .frame(height: 3)
            Image(systemName: "speaker.wave.3.fill")
                .font(.system(size: 11))
                .foregroundStyle(.white.opacity(0.5))
        }
    }

    // MARK: - Helpers

    private func controlButton(_ name: String, size: CGFloat = 18, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: name)
                .font(.system(size: size, weight: .medium))
                .foregroundStyle(.white)
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func formatTime(_ seconds: Double) -> String {
        guard seconds.isFinite, seconds > 0 else { return "0:00" }
        let total = Int(seconds)
        return "\(total / 60):\(String(format: "%02d", total % 60))"
    }
}
