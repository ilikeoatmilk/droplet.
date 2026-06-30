// Canvaz/MenuBar/StatusBarController.swift
import AppKit
import SwiftUI
import ServiceManagement

@MainActor
final class StatusBarController {
    private let statusItem: NSStatusItem
    private var popover: NSPopover
    private var eventMonitor: Any?
    private let state = PlayerState()
    private let bridge: SpotifyAppleScriptBridge
    private var iconTimer: Timer?
    private var trackDidChangeObserver: NSObjectProtocol?
    private var expandedDidChangeObserver: NSObjectProtocol?
    private let canvasService = CanvasService()
    private let webAPI = SpotifyWebAPI()

    init() {
        bridge = SpotifyAppleScriptBridge(state: state)
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        popover = NSPopover()
        popover.behavior = .transient
        popover.animates = true
        popover.contentViewController = NSHostingController(
            rootView: PopoverView(state: state, bridge: bridge)
        )

        setupButton()
        setupCanvasObserver()
        bridge.startPolling()
        startIconAnimation()
    }

    // MARK: - Button + Icon

    private func setupButton() {
        guard let button = statusItem.button else { return }
        // Handle both left and right mouse up in the same action
        button.action = #selector(togglePopover(_:))
        button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        button.target = self
        // Do NOT set button.menu — it intercepts all clicks and kills the popover
        updateIcon()
    }

    private func buildSettingsMenu() -> NSMenu {
        let menu = NSMenu()
        if !webAPI.isAuthenticated() {
            let connectItem = NSMenuItem(title: "Connect Spotify", action: #selector(connectSpotify), keyEquivalent: "")
            connectItem.target = self
            menu.addItem(connectItem)
            menu.addItem(.separator())
        }
        let launchItem = NSMenuItem(title: "Launch at Login", action: #selector(toggleLaunchAtLogin), keyEquivalent: "")
        launchItem.target = self
        menu.addItem(launchItem)
        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: "Quit Canvaz", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
        return menu
    }

    private func startIconAnimation() {
        iconTimer = Timer.scheduledTimer(withTimeInterval: 0.15, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.tickIcon() }
        }
    }

    private var iconPhase: Double = 0
    private func tickIcon() {
        iconPhase += state.isPlaying ? 0.3 : 0
        let isPlaying = state.isPlaying
        let phase = iconPhase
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

    private func updateIcon() { tickIcon() }

    // MARK: - Popover

    @objc private func togglePopover(_ sender: NSStatusBarButton) {
        guard let event = NSApp.currentEvent else { return }
        if event.type == .rightMouseUp {
            // Show settings menu manually so left-click still opens the popover
            let menu = buildSettingsMenu()
            menu.popUp(positioning: nil, at: NSPoint(x: 0, y: sender.bounds.height + 4), in: sender)
        } else {
            if popover.isShown {
                closePopover()
            } else {
                openPopover(sender)
            }
        }
    }

    private func openPopover(_ sender: NSStatusBarButton) {
        // Resize popover to match current state
        let size = state.isExpanded
            ? NSSize(width: 600, height: 700)
            : NSSize(width: 320, height: 420)
        popover.contentSize = size
        popover.show(relativeTo: sender.bounds, of: sender, preferredEdge: .minY)

        eventMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] _ in
            self?.closePopover()
        }
    }

    private func closePopover() {
        popover.performClose(nil)
        if let monitor = eventMonitor {
            NSEvent.removeMonitor(monitor)
            eventMonitor = nil
        }
    }

    // MARK: - Canvas / Color observer

    private func setupCanvasObserver() {
        // Track change → refresh Canvas URL and colors
        trackDidChangeObserver = NotificationCenter.default.addObserver(
            forName: .spotifyTrackDidChange,
            object: nil,
            queue: .main
        ) { [weak self] notification in
            guard let self, let uri = notification.object as? String else { return }
            Task { await self.refreshCanvas(trackURI: uri) }
        }

        // Expand/collapse → resize popover (registered once here, not per track)
        expandedDidChangeObserver = NotificationCenter.default.addObserver(
            forName: Notification.Name("CanvazExpandedDidChange"),
            object: nil,
            queue: .main
        ) { [weak self] _ in
            guard let self, self.popover.isShown else { return }
            let size = self.state.isExpanded
                ? NSSize(width: 600, height: 700)
                : NSSize(width: 320, height: 420)
            NSAnimationContext.runAnimationGroup { ctx in
                ctx.duration = 0.4
                self.popover.contentSize = size
            }
        }
    }

    private func refreshCanvas(trackURI: String) async {
        guard let token = await webAPI.accessToken else {
            // No token — clear canvas, let album art fallback handle it
            state.canvasURL = nil
            await extractColorsFromArtwork()
            return
        }

        let url = await canvasService.fetchCanvasURL(trackURI: trackURI, accessToken: token)
        state.canvasURL = url

        if let url {
            await extractColorsFromCanvas(url: url)
        } else {
            await extractColorsFromArtwork()
        }
    }

    private func extractColorsFromCanvas(url: URL) async {
        guard let (data, _) = try? await URLSession.shared.data(from: url),
              let imageSource = CGImageSourceCreateWithData(data as CFData, nil),
              let cgImage = CGImageSourceCreateImageAtIndex(imageSource, 0, nil)
        else {
            await extractColorsFromArtwork()
            return
        }
        let palette = ColorExtractor.extract(from: cgImage)
        withAnimation(.easeOut(duration: 0.6)) {
            state.accentColor = palette.accent
            state.secondaryColor = palette.secondary
        }
    }

    private func extractColorsFromArtwork() async {
        guard let artURL = state.artworkURL,
              let (data, _) = try? await URLSession.shared.data(from: artURL),
              let imageSource = CGImageSourceCreateWithData(data as CFData, nil),
              let cgImage = CGImageSourceCreateImageAtIndex(imageSource, 0, nil)
        else { return }
        let palette = ColorExtractor.extract(from: cgImage)
        withAnimation(.easeOut(duration: 0.6)) {
            state.accentColor = palette.accent
            state.secondaryColor = palette.secondary
        }
    }

    @objc private func connectSpotify() {
        // ASWebAuthenticationSession needs a real visible window as its anchor.
        // LSUIElement apps have none, so we create one just for the auth flow.
        let anchor = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 400, height: 300),
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        anchor.title = "Connect Spotify"
        anchor.center()
        anchor.makeKeyAndOrderFront(nil)
        Task {
            try? await webAPI.authenticate(presentationAnchor: anchor)
            anchor.close()
        }
    }

    @objc private func toggleLaunchAtLogin() {
        let service = SMAppService.mainApp
        do {
            if service.status == .enabled {
                try service.unregister()
            } else {
                try service.register()
            }
        } catch {
            // Silently fail — launch at login is non-critical
        }
    }

    nonisolated deinit {
        MainActor.assumeIsolated {
            iconTimer?.invalidate()
            trackDidChangeObserver.map { NotificationCenter.default.removeObserver($0) }
            expandedDidChangeObserver.map { NotificationCenter.default.removeObserver($0) }
            eventMonitor.map { NSEvent.removeMonitor($0) }
        }
    }
}
