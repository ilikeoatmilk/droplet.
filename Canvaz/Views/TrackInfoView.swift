// Canvaz/Views/TrackInfoView.swift
import SwiftUI

@MainActor
struct TrackInfoView: View {
    let state: PlayerState
    var titleSize: CGFloat = 17
    var artistSize: CGFloat = 13

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(state.trackName.isEmpty ? "Nothing playing" : state.trackName)
                .font(.system(size: titleSize, weight: .semibold, design: .rounded))
                .foregroundStyle(state.accentColor)
                .lineLimit(1)

            if !state.artistName.isEmpty {
                Text("\(state.artistName) · \(state.albumName)")
                    .font(.system(size: artistSize))
                    .foregroundStyle(.white.opacity(0.55))
                    .lineLimit(1)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
