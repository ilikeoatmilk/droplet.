// Canvaz/App/OnboardingWindowController.swift
import AppKit
import SwiftUI

// Borderless windows can't become key by default, which would block button clicks.
private final class OnboardingPanel: NSWindow {
    override var canBecomeKey: Bool { true }
}

@MainActor
final class OnboardingWindowController {
    private var window: NSWindow?

    private static let defaultsKey = "hasCompletedOnboarding"

    static var hasCompletedOnboarding: Bool {
        get { UserDefaults.standard.bool(forKey: defaultsKey) }
        set { UserDefaults.standard.set(newValue, forKey: defaultsKey) }
    }

    func showIfNeeded() {
        guard !Self.hasCompletedOnboarding else { return }
        show()
    }

    func show() {
        if let window {
            window.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
            return
        }

        let hosting = NSHostingController(
            rootView: OnboardingView(onContinue: { [weak self] in self?.dismiss() })
        )

        let panel = OnboardingPanel(contentViewController: hosting)
        panel.styleMask = [.borderless]
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.level = .floating
        panel.isMovableByWindowBackground = true
        panel.isReleasedWhenClosed = false
        panel.center()

        window = panel
        panel.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    private func dismiss() {
        Self.hasCompletedOnboarding = true
        window?.close()
        window = nil
    }
}
