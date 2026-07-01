// Canvaz/Views/ControlsView.swift
import SwiftUI

@MainActor
struct ControlsView: View {
    let state: PlayerState
    let bridge: SpotifyAppleScriptBridge
    var compact: Bool = true

    var body: some View {
        VStack(spacing: compact ? 10 : 14) {
            scrubBar
            buttonsRow
            if !compact { volumeRow }
        }
    }

    // MARK: - Liquid Glass Scrub Bar

    private var scrubBar: some View {
        VStack(spacing: 5) {
            GeometryReader { geo in
                let ratio = min(max(state.progress, 0), 1)
                let fillW = geo.size.width * ratio
                let trackH: CGFloat = compact ? 4 : 5
                let thumbD: CGFloat = compact ? 14 : 16

                ZStack(alignment: .leading) {
                    // Glass track
                    glassTrack(height: trackH)

                    // Glowing accent fill
                    Capsule()
                        .fill(state.accentColor)
                        .frame(width: max(fillW, trackH), height: trackH)
                        .shadow(color: state.accentColor.opacity(0.7), radius: 5)

                    // Sphere thumb
                    sphereThumb(size: thumbD, accentColor: state.accentColor)
                        .offset(x: max(0, fillW - thumbD / 2))
                }
                .frame(height: thumbD)
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { value in
                            let r = max(0, min(1, value.location.x / geo.size.width))
                            bridge.seek(to: r * state.duration)
                        }
                )
            }
            .frame(height: compact ? 14 : 16)

            if !compact {
                HStack {
                    Text(formatTime(state.progress * state.duration))
                    Spacer()
                    Text(formatTime(state.duration))
                }
                .font(.system(size: 11, weight: .medium, design: .monospaced))
                .foregroundStyle(.white.opacity(0.5))
            }
        }
    }

    // MARK: - Buttons

    private var buttonsRow: some View {
        HStack(spacing: compact ? 20 : 36) {
            controlButton("backward.end.fill", size: compact ? 18 : 22) { bridge.previousTrack() }
            controlButton(state.isPlaying ? "pause.fill" : "play.fill", size: compact ? 24 : 30) {
                state.isPlaying ? bridge.pause() : bridge.play()
            }
            controlButton("forward.end.fill", size: compact ? 18 : 22) { bridge.nextTrack() }
        }
    }

    // MARK: - Liquid Glass Volume

    private var volumeRow: some View {
        HStack(spacing: 10) {
            Image(systemName: "speaker.fill")
                .font(.system(size: 11))
                .foregroundStyle(.white.opacity(0.5))

            GeometryReader { geo in
                let fillW = geo.size.width * min(max(state.volume, 0), 1)
                let trackH: CGFloat = 4
                let thumbD: CGFloat = 14

                ZStack(alignment: .leading) {
                    glassTrack(height: trackH)

                    Capsule()
                        .fill(state.accentColor)
                        .frame(width: max(fillW, trackH), height: trackH)
                        .shadow(color: state.accentColor.opacity(0.7), radius: 5)

                    sphereThumb(size: thumbD, accentColor: state.accentColor)
                        .offset(x: max(0, fillW - thumbD / 2))
                }
                .frame(height: thumbD)
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { value in
                            let v = max(0, min(1, value.location.x / geo.size.width))
                            state.volume = v
                            bridge.setVolume(v)
                        }
                )
            }
            .frame(height: 14)

            Image(systemName: "speaker.wave.3.fill")
                .font(.system(size: 11))
                .foregroundStyle(.white.opacity(0.5))
        }
    }

    // MARK: - Shared liquid glass components

    private func glassTrack(height: CGFloat) -> some View {
        // Flat translucent fill instead of .ultraThinMaterial — the scrub bar redraws every
        // second while playing, and backdrop-blur materials resample their background on
        // every redraw, which is needless cost for a static-looking track.
        Capsule()
            .fill(Color.white.opacity(0.14))
            .overlay(
                Capsule()
                    .stroke(
                        LinearGradient(
                            colors: [.white.opacity(0.3), .white.opacity(0.08)],
                            startPoint: .top,
                            endPoint: .bottom
                        ),
                        lineWidth: 0.5
                    )
            )
            .frame(height: height)
    }

    private func sphereThumb(size: CGFloat, accentColor: Color) -> some View {
        Circle()
            .fill(
                RadialGradient(
                    colors: [.white, Color(white: 0.86)],
                    center: UnitPoint(x: 0.35, y: 0.3),
                    startRadius: 0,
                    endRadius: size / 2
                )
            )
            .frame(width: size, height: size)
            .shadow(color: .black.opacity(0.28), radius: 3, x: 0, y: 1.5)
            .shadow(color: accentColor.opacity(0.45), radius: 6)
    }

    // MARK: - Control button

    private func controlButton(_ name: String, size: CGFloat = 18, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: name)
                .font(.system(size: size, weight: .medium))
                .foregroundStyle(.white)
                .shadow(color: .black.opacity(0.3), radius: 2, x: 0, y: 1)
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
