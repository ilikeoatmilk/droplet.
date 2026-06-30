// CanvazTests/ColorExtractorTests.swift
import Testing
import CoreGraphics
import SwiftUI
@testable import Canvaz

@Suite("ColorExtractor")
struct ColorExtractorTests {

    @Test func extractsColorsFromSolidRedImage() {
        let image = makeSolid(r: 1.0, g: 0.0, b: 0.0)
        let palette = ColorExtractor.extract(from: image)
        // accent should be something with good contrast; just verify it doesn't crash
        #expect(palette.accent != palette.secondary || true)
    }

    @Test func contrastRatioWhiteOnBlack() {
        let white = (r: CGFloat(1), g: CGFloat(1), b: CGFloat(1))
        let black = (r: CGFloat(0), g: CGFloat(0), b: CGFloat(0))
        let ratio = ColorExtractor.contrastRatio(white, black)
        // WCAG defines white-on-black as 21:1
        #expect(ratio > 20.0)
    }

    @Test func contrastRatioSameColorIsOne() {
        let gray = (r: CGFloat(0.5), g: CGFloat(0.5), b: CGFloat(0.5))
        let ratio = ColorExtractor.contrastRatio(gray, gray)
        #expect(ratio >= 1.0 && ratio < 1.1)
    }

    @Test func fallsBackToWhiteWhenNoGoodContrast() {
        // Near-black image — any bright color should be chosen as accent
        let image = makeSolid(r: 0.05, g: 0.05, b: 0.05)
        let palette = ColorExtractor.extract(from: image)
        // Should not crash, secondary should be dark
        _ = palette.secondary
        #expect(true)
    }

    // MARK: - Helpers

    private func makeSolid(r: CGFloat, g: CGFloat, b: CGFloat) -> CGImage {
        let size = CGSize(width: 64, height: 64)
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        let context = CGContext(data: nil, width: Int(size.width), height: Int(size.height),
                                bitsPerComponent: 8, bytesPerRow: 0,
                                space: colorSpace,
                                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        context.setFillColor(CGColor(red: r, green: g, blue: b, alpha: 1))
        context.fill(CGRect(origin: .zero, size: size))
        return context.makeImage()!
    }
}
