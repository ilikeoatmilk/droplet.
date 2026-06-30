// Canvaz/Canvas/CanvasPlayerView.swift
import AVKit
import SwiftUI

struct CanvasPlayerView: NSViewRepresentable {
    var canvasURL: URL?
    var artworkURL: URL?

    func makeNSView(context: Context) -> CanvasNSView {
        CanvasNSView()
    }

    func updateNSView(_ nsView: CanvasNSView, context: Context) {
        nsView.update(canvasURL: canvasURL, artworkURL: artworkURL)
    }
}

@MainActor
final class CanvasNSView: NSView {
    private var playerLayer: AVPlayerLayer?
    private var imageLayer: CALayer?
    private var player: AVQueuePlayer?
    private var looper: AVPlayerLooper?
    private var currentCanvasURL: URL?
    private var currentArtworkURL: URL?
    private var imageTask: Task<Void, Never>?

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        layer?.backgroundColor = NSColor.black.cgColor
    }

    required init?(coder: NSCoder) { fatalError() }

    override func layout() {
        super.layout()
        playerLayer?.frame = bounds
        imageLayer?.frame = bounds
    }

    func update(canvasURL: URL?, artworkURL: URL?) {
        if canvasURL != currentCanvasURL {
            currentCanvasURL = canvasURL
            currentArtworkURL = artworkURL
            if let url = canvasURL {
                showVideo(url: url)
            } else {
                showArtwork(url: artworkURL)
            }
        } else if canvasURL == nil, artworkURL != currentArtworkURL {
            // Canvas is still absent but artwork changed (track skip with no canvas)
            currentArtworkURL = artworkURL
            showArtwork(url: artworkURL)
        }
    }

    // MARK: - Private

    private func showVideo(url: URL) {
        imageTask?.cancel()
        imageTask = nil
        removeImageLayer()
        let item = AVPlayerItem(url: url)
        let q = AVQueuePlayer()
        let l = AVPlayerLooper(player: q, templateItem: item)
        player = q
        looper = l

        if playerLayer == nil {
            let pl = AVPlayerLayer(player: q)
            pl.videoGravity = .resizeAspectFill
            pl.frame = bounds
            layer?.insertSublayer(pl, at: 0)
            playerLayer = pl
        } else {
            playerLayer?.player = q
        }
        q.play()
    }

    private func showArtwork(url: URL?) {
        imageTask?.cancel()
        imageTask = nil
        player?.pause()
        player = nil
        looper = nil
        playerLayer?.removeFromSuperlayer()
        playerLayer = nil
        removeImageLayer()

        guard let url else { return }
        let il = CALayer()
        il.frame = bounds
        il.contentsGravity = .resizeAspectFill
        layer?.insertSublayer(il, at: 0)
        imageLayer = il

        imageTask = Task {
            guard let (data, _) = try? await URLSession.shared.data(from: url),
                  !Task.isCancelled,
                  let nsImage = NSImage(data: data),
                  let cgImage = nsImage.cgImage(forProposedRect: nil, context: nil, hints: nil)
            else { return }
            await MainActor.run { [weak self] in
                guard self?.imageLayer === il else { return }
                il.contents = cgImage
            }
        }
    }

    private func removeImageLayer() {
        imageLayer?.removeFromSuperlayer()
        imageLayer = nil
    }
}
