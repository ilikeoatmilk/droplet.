// Canvaz/Canvas/ColorExtractor.swift
import CoreImage
import CoreGraphics
import SwiftUI

enum ColorExtractor {

    // MARK: - Public

    static func extract(from image: CGImage) -> (accent: Color, secondary: Color) {
        let samples = sample(image: image, gridSize: 4)
        let clusters = kmeans(samples, k: 5, iterations: 3)
        let sorted = clusters.sorted { chroma($0) > chroma($1) }

        let panelBg = (r: CGFloat(0.1), g: CGFloat(0.1), b: CGFloat(0.1))
        let accent = sorted.first(where: { contrastRatio($0, panelBg) >= 4.5 })
            ?? (r: 1.0, g: 1.0, b: 1.0)
        let secondary = sorted.dropFirst().first ?? (r: CGFloat(0.15), g: CGFloat(0.15), b: CGFloat(0.15))

        return (Color(red: accent.r, green: accent.g, blue: accent.b),
                Color(red: secondary.r, green: secondary.g, blue: secondary.b))
    }

    // MARK: - Contrast (WCAG 2.1)

    static func contrastRatio(
        _ c1: (r: CGFloat, g: CGFloat, b: CGFloat),
        _ c2: (r: CGFloat, g: CGFloat, b: CGFloat)
    ) -> CGFloat {
        let l1 = relativeLuminance(c1) + 0.05
        let l2 = relativeLuminance(c2) + 0.05
        return l1 > l2 ? l1 / l2 : l2 / l1
    }

    // MARK: - Private

    // Creating a CIContext spins up a Metal/CPU rendering pipeline — expensive to redo
    // on every track change, so it's built once and reused.
    private static let ciContext = CIContext()

    private static func sample(image: CGImage, gridSize: Int) -> [(r: CGFloat, g: CGFloat, b: CGFloat)] {
        let ciImage = CIImage(cgImage: image)
        let w = CGFloat(image.width) / CGFloat(gridSize)
        let h = CGFloat(image.height) / CGFloat(gridSize)
        let ctx = ciContext
        var results: [(r: CGFloat, g: CGFloat, b: CGFloat)] = []

        for row in 0..<gridSize {
            for col in 0..<gridSize {
                let rect = CGRect(x: CGFloat(col) * w, y: CGFloat(row) * h, width: w, height: h)
                guard let filter = CIFilter(name: "CIAreaAverage",
                                            parameters: [kCIInputImageKey: ciImage,
                                                         kCIInputExtentKey: CIVector(cgRect: rect)]) else { continue }
                guard let output = filter.outputImage,
                      let cgOut = ctx.createCGImage(output,
                                                    from: output.extent,
                                                    format: .RGBA8,
                                                    colorSpace: CGColorSpaceCreateDeviceRGB()),
                      let data = cgOut.dataProvider?.data,
                      let ptr = CFDataGetBytePtr(data) else { continue }
                let r = CGFloat(ptr[0]) / 255.0
                let g = CGFloat(ptr[1]) / 255.0
                let b = CGFloat(ptr[2]) / 255.0
                results.append((r: r, g: g, b: b))
            }
        }
        return results.isEmpty ? [(r: 1, g: 1, b: 1)] : results
    }

    private static func kmeans(
        _ points: [(r: CGFloat, g: CGFloat, b: CGFloat)],
        k: Int,
        iterations: Int
    ) -> [(r: CGFloat, g: CGFloat, b: CGFloat)] {
        guard points.count >= k else { return points }
        var centroids = Array(points.prefix(k))

        for _ in 0..<iterations {
            var clusters = Array(repeating: [(r: CGFloat, g: CGFloat, b: CGFloat)](), count: k)
            for point in points {
                let nearest = centroids.indices.min(by: { distance(point, centroids[$0]) < distance(point, centroids[$1]) })!
                clusters[nearest].append(point)
            }
            centroids = clusters.map { cluster in
                guard !cluster.isEmpty else { return (r: 0, g: 0, b: 0) }
                let r = cluster.map(\.r).reduce(0, +) / CGFloat(cluster.count)
                let g = cluster.map(\.g).reduce(0, +) / CGFloat(cluster.count)
                let b = cluster.map(\.b).reduce(0, +) / CGFloat(cluster.count)
                return (r: r, g: g, b: b)
            }
        }
        return centroids
    }

    private static func distance(
        _ a: (r: CGFloat, g: CGFloat, b: CGFloat),
        _ b: (r: CGFloat, g: CGFloat, b: CGFloat)
    ) -> CGFloat {
        sqrt(pow(a.r - b.r, 2) + pow(a.g - b.g, 2) + pow(a.b - b.b, 2))
    }

    private static func chroma(_ c: (r: CGFloat, g: CGFloat, b: CGFloat)) -> CGFloat {
        let max = Swift.max(c.r, c.g, c.b)
        let min = Swift.min(c.r, c.g, c.b)
        return max - min
    }

    private static func relativeLuminance(_ c: (r: CGFloat, g: CGFloat, b: CGFloat)) -> CGFloat {
        func linearize(_ v: CGFloat) -> CGFloat {
            v <= 0.04045 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4)
        }
        return 0.2126 * linearize(c.r) + 0.7152 * linearize(c.g) + 0.0722 * linearize(c.b)
    }
}
