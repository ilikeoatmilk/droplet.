// Canvaz/Canvas/CanvasPlayerView.swift
import AVKit
import SwiftUI

struct CanvasPlayerView: NSViewRepresentable {
    var canvasURL: URL?
    var artworkURL: URL?

    func makeNSView(context: Context) -> CanvasNSView { CanvasNSView() }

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
                crossfadeToArtwork(url: artworkURL)
            }
        } else if canvasURL == nil, artworkURL != currentArtworkURL {
            currentArtworkURL = artworkURL
            crossfadeToArtwork(url: artworkURL)
        }
    }

    // MARK: - Private

    private func showVideo(url: URL) {
        imageTask?.cancel()
        imageTask = nil
        removeImageLayer(animated: true)

        let item = AVPlayerItem(url: url)
        let q = AVQueuePlayer()
        let l = AVPlayerLooper(player: q, templateItem: item)
        player = q
        looper = l

        if playerLayer == nil {
            let pl = AVPlayerLayer(player: q)
            pl.videoGravity = .resizeAspectFill
            pl.frame = bounds
            pl.opacity = 0
            layer?.insertSublayer(pl, at: 0)
            playerLayer = pl
        } else {
            playerLayer?.player = q
        }
        q.play()

        CATransaction.begin()
        CATransaction.setAnimationDuration(0.5)
        playerLayer?.opacity = 1
        CATransaction.commit()
    }

    private func crossfadeToArtwork(url: URL?) {
        imageTask?.cancel()
        imageTask = nil

        // Stop and remove video
        player?.pause()
        player = nil
        looper = nil
        let oldPlayerLayer = playerLayer
        playerLayer = nil

        guard let url else {
            removeImageLayer(animated: true)
            CATransaction.begin()
            CATransaction.setAnimationDuration(0.4)
            oldPlayerLayer?.opacity = 0
            CATransaction.setCompletionBlock { oldPlayerLayer?.removeFromSuperlayer() }
            CATransaction.commit()
            return
        }

        // Create incoming layer at opacity 0
        let incoming = CALayer()
        incoming.frame = bounds
        incoming.contentsGravity = .resizeAspectFill
        incoming.opacity = 0
        layer?.insertSublayer(incoming, at: 0)

        let outgoing = imageLayer
        imageLayer = incoming

        imageTask = Task {
            guard let (data, _) = try? await URLSession.shared.data(from: url),
                  !Task.isCancelled,
                  let nsImage = NSImage(data: data),
                  let cgImage = nsImage.cgImage(forProposedRect: nil, context: nil, hints: nil)
            else {
                await MainActor.run { [weak self] in
                    if self?.imageLayer === incoming {
                        incoming.removeFromSuperlayer()
                        self?.imageLayer = outgoing
                    }
                }
                return
            }

            await MainActor.run { [weak self] in
                guard self?.imageLayer === incoming else { return }
                incoming.contents = cgImage

                CATransaction.begin()
                CATransaction.setAnimationDuration(0.5)
                CATransaction.setAnimationTimingFunction(CAMediaTimingFunction(name: .easeInEaseOut))
                incoming.opacity = 1
                outgoing?.opacity = 0
                oldPlayerLayer?.opacity = 0
                CATransaction.setCompletionBlock {
                    outgoing?.removeFromSuperlayer()
                    oldPlayerLayer?.removeFromSuperlayer()
                }
                CATransaction.commit()
            }
        }
    }

    private func removeImageLayer(animated: Bool) {
        guard let old = imageLayer else { return }
        imageLayer = nil
        if animated {
            CATransaction.begin()
            CATransaction.setAnimationDuration(0.4)
            old.opacity = 0
            CATransaction.setCompletionBlock { old.removeFromSuperlayer() }
            CATransaction.commit()
        } else {
            old.removeFromSuperlayer()
        }
    }
}
