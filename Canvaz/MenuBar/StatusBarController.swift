// Canvaz/MenuBar/StatusBarController.swift
import AppKit
import SwiftUI
import ServiceManagement

// Proxy object so CADisplayLink can call into a @MainActor class safely.
private final class DisplayProxy: NSObject {
    nonisolated(unsafe) var onTick: ((CFTimeInterval) -> Void)?
    @objc func tick(_ link: CADisplayLink) { onTick?(link.timestamp) }
}

@MainActor
final class StatusBarController {
    private let statusItem: NSStatusItem
    private var popover: NSPopover
    private var eventMonitor: Any?
    private let state = PlayerState()
    private let bridge: SpotifyAppleScriptBridge
    private var trackDidChangeObserver: NSObjectProtocol?

    // Icon animation — driven by CADisplayLink for a true 60fps redraw
    private var displayLink: CADisplayLink?
    private var displayProxy: DisplayProxy?
    private var iconPhase: Double = 0
    private var iconLastTime: CFTimeInterval = 0

    // Popover show/hide blur dissolve
    private let dissolveBlurRadius: CGFloat = 22
    private let dissolveDuration: CFTimeInterval = 0.3

    init() {
        bridge = SpotifyAppleScriptBridge(state: state)
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        popover = NSPopover()
        popover.behavior = .transient
        popover.animates = false // replaced with a custom blur dissolve below
        popover.contentViewController = NSHostingController(
            rootView: PopoverView(state: state, bridge: bridge)
        )

        setupButton()
        setupObservers()
        bridge.startPolling()
        startIconAnimation()
    }

    // MARK: - Button + Icon

    private func setupButton() {
        guard let button = statusItem.button else { return }
        button.action = #selector(togglePopover(_:))
        button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        button.target = self
        drawIcon(isPlaying: false, phase: 0)
    }

    private func buildSettingsMenu() -> NSMenu {
        let menu = NSMenu()
        let launchItem = NSMenuItem(title: "Launch at Login", action: #selector(toggleLaunchAtLogin), keyEquivalent: "")
        launchItem.target = self
        menu.addItem(launchItem)
        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: "Quit Droplet", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
        return menu
    }

    private func startIconAnimation() {
        let proxy = DisplayProxy()
        proxy.onTick = { [weak self] timestamp in
            MainActor.assumeIsolated { self?.tickIcon(timestamp: timestamp) }
        }
        let link = CADisplayLink(target: proxy, selector: #selector(DisplayProxy.tick(_:)))
        // True 60fps while actually animating; paused (zero wakeups) otherwise — see observePlaybackState().
        link.preferredFrameRateRange = CAFrameRateRange(minimum: 60, maximum: 60, preferred: 60)
        link.add(to: .main, forMode: .common)
        link.isPaused = !state.isPlaying
        displayLink = link
        displayProxy = proxy

        observePlaybackState()
    }

    // Starts/stops the display link based on isPlaying, instead of letting it run forever
    // at full rate just to early-return on every frame while paused.
    private func observePlaybackState() {
        withObservationTracking {
            _ = state.isPlaying
        } onChange: { [weak self] in
            Task { @MainActor in
                guard let self else { return }
                let isPlaying = self.state.isPlaying
                self.displayLink?.isPaused = !isPlaying
                if !isPlaying {
                    self.iconLastTime = 0
                    self.drawIcon(isPlaying: false, phase: 0)
                }
                self.observePlaybackState()
            }
        }
    }

    private func tickIcon(timestamp: CFTimeInterval) {
        // Clamp dt so a long pause doesn't jump the phase once resumed
        let dt = iconLastTime == 0 ? 0 : min(timestamp - iconLastTime, 0.1)
        iconLastTime = timestamp
        iconPhase += dt * 2.0
        drawIcon(isPlaying: true, phase: iconPhase)
    }

    private func drawIcon(isPlaying: Bool, phase: Double) {
        let image = NSImage(size: NSSize(width: 20, height: 16), flipped: false) { rect in
            let bars = 3
            let barWidth: CGFloat = 3
            let gap: CGFloat = 2
            let totalWidth = CGFloat(bars) * barWidth + CGFloat(bars - 1) * gap
            var x = (rect.width - totalWidth) / 2
            for i in 0..<bars {
                let heightRatio: CGFloat = isPlaying
                    ? 0.4 + 0.6 * abs(sin(phase + Double(i) * 1.2))
                    : 0.35
                let barHeight = rect.height * heightRatio
                let y = (rect.height - barHeight) / 2
                let barRect = NSRect(x: x, y: y, width: barWidth, height: barHeight)
                NSColor.white.setFill()
                NSBezierPath(roundedRect: barRect, xRadius: 1.5, yRadius: 1.5).fill()
                x += barWidth + gap
            }
            return true
        }
        image.isTemplate = true
        statusItem.button?.image = image
    }

    // MARK: - Popover

    @objc private func togglePopover(_ sender: NSStatusBarButton) {
        guard let event = NSApp.currentEvent else { return }
        if event.type == .rightMouseUp {
            let menu = buildSettingsMenu()
            menu.popUp(positioning: nil, at: NSPoint(x: 0, y: sender.bounds.height + 4), in: sender)
        } else {
            if popover.isShown { closePopover() } else { openPopover(sender) }
        }
    }

    private static let popoverSize = NSSize(width: 320, height: 444)

    private func openPopover(_ sender: NSStatusBarButton) {
        popover.contentSize = Self.popoverSize

        guard let contentView = popover.contentViewController?.view else {
            popover.show(relativeTo: sender.bounds, of: sender, preferredEdge: .minY)
            return
        }

        applyBlur(to: contentView, radius: dissolveBlurRadius)
        contentView.alphaValue = 0

        popover.show(relativeTo: sender.bounds, of: sender, preferredEdge: .minY)

        NSAnimationContext.runAnimationGroup { ctx in
            ctx.duration = dissolveDuration
            ctx.timingFunction = CAMediaTimingFunction(name: .easeOut)
            contentView.animator().alphaValue = 1
        }
        animateBlur(on: contentView, from: dissolveBlurRadius, to: 0, duration: dissolveDuration)

        eventMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] _ in
            self?.closePopover()
        }
    }

    private func closePopover() {
        if let monitor = eventMonitor {
            NSEvent.removeMonitor(monitor)
            eventMonitor = nil
        }

        guard let contentView = popover.contentViewController?.view else {
            popover.performClose(nil)
            return
        }

        NSAnimationContext.runAnimationGroup({ ctx in
            ctx.duration = dissolveDuration * 0.75
            ctx.timingFunction = CAMediaTimingFunction(name: .easeIn)
            contentView.animator().alphaValue = 0
        }, completionHandler: { [weak self] in
            self?.popover.performClose(nil)
        })
        animateBlur(on: contentView, from: 0, to: dissolveBlurRadius, duration: dissolveDuration * 0.75)
    }

    // MARK: - Blur dissolve helpers

    private func applyBlur(to view: NSView, radius: CGFloat) {
        view.wantsLayer = true
        guard let layer = view.layer else { return }
        let blur = CIFilter(name: "CIGaussianBlur")
        blur?.name = "dissolveBlur"
        layer.filters = [blur].compactMap { $0 }
        layer.setValue(radius, forKeyPath: "filters.dissolveBlur.inputRadius")
    }

    private func animateBlur(on view: NSView, from: CGFloat, to: CGFloat, duration: CFTimeInterval) {
        guard let layer = view.layer else { return }
        let anim = CABasicAnimation(keyPath: "filters.dissolveBlur.inputRadius")
        anim.fromValue = from
        anim.toValue = to
        anim.duration = duration
        anim.timingFunction = CAMediaTimingFunction(name: .easeOut)
        layer.add(anim, forKey: "dissolveBlurAnim")
        layer.setValue(to, forKeyPath: "filters.dissolveBlur.inputRadius")
    }

    // MARK: - Observers

    private func setupObservers() {
        trackDidChangeObserver = NotificationCenter.default.addObserver(
            forName: .spotifyTrackDidChange,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            guard let self else { return }
            Task { await self.refreshColors() }
        }
    }

    // MARK: - Color extraction from artwork

    private func refreshColors() async {
        // Small delay so artworkURL is set after the track change notification
        try? await Task.sleep(for: .milliseconds(300))
        guard let artURL = state.artworkURL,
              let (data, _) = try? await URLSession.shared.data(from: artURL),
              let imageSource = CGImageSourceCreateWithData(data as CFData, nil),
              let cgImage = CGImageSourceCreateImageAtIndex(imageSource, 0, nil)
        else { return }
        let palette = ColorExtractor.extract(from: cgImage)
        withAnimation(.easeOut(duration: 0.7)) {
            state.accentColor = palette.accent
            state.secondaryColor = palette.secondary
        }
    }

    @objc private func toggleLaunchAtLogin() {
        let service = SMAppService.mainApp
        do {
            if service.status == .enabled { try service.unregister() }
            else { try service.register() }
        } catch {}
    }

    nonisolated deinit {
        MainActor.assumeIsolated {
            displayLink?.invalidate()
            displayProxy = nil
            trackDidChangeObserver.map { NotificationCenter.default.removeObserver($0) }
            eventMonitor.map { NSEvent.removeMonitor($0) }
        }
    }
}
