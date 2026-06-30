// Canvaz/Views/TrackInfoView.swift
import SwiftUI

@MainActor
struct TrackInfoView: View {
    let state: PlayerState
    var titleSize: CGFloat = 17
    var artistSize: CGFloat = 13

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(state.trackName.isEmpty ? "Nothing playing" : state.trackName)
                .font(.system(size: titleSize, weight: .semibold, design: .rounded))
                .foregroundStyle(.white)
                .shadow(color: .black.opacity(0.6), radius: 4, x: 0, y: 1)
                .lineLimit(1)

            if !state.artistName.isEmpty {
                Text("\(state.artistName) · \(state.albumName)")
                    .font(.system(size: artistSize))
                    .foregroundStyle(.white.opacity(0.7))
                    .shadow(color: .black.opacity(0.5), radius: 3, x: 0, y: 1)
                    .lineLimit(1)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
