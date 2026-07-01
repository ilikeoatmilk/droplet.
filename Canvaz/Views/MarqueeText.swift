// Canvaz/Views/MarqueeText.swift
import SwiftUI

// Scrolls its text horizontally only when it's too wide to fit; otherwise sits still.
@MainActor
struct MarqueeText: View {
    let text: String
    let font: Font
    let lineHeight: CGFloat

    @State private var animate = false
    @State private var overflowWidth: CGFloat = 0

    var body: some View {
        GeometryReader { geo in
            Text(text)
                .font(font)
                .fixedSize()
                .background(
                    GeometryReader { textGeo in
                        Color.clear.onAppear {
                            let overflow = max(0, textGeo.size.width - geo.size.width)
                            overflowWidth = overflow
                            guard overflow > 0 else { return }
                            withAnimation(
                                .linear(duration: Double(overflow) / 26 + 1.6)
                                    .repeatForever(autoreverses: true)
                                    .delay(1.4)
                            ) {
                                animate = true
                            }
                        }
                    }
                )
                .offset(x: animate ? -overflowWidth : 0)
        }
        .frame(height: lineHeight)
        .clipped()
    }
}
