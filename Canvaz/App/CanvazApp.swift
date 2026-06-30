// Canvaz/App/CanvazApp.swift
import SwiftUI

@main
struct CanvazApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    var body: some Scene {
        Settings { EmptyView() }
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusBarController: StatusBarController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        statusBarController = StatusBarController()
    }

    // ASWebAuthenticationSession intercepts canvaz:// callbacks internally.
    // This no-op prevents a crash if the URL reaches AppDelegate instead.
    func application(_ application: NSApplication, open urls: [URL]) {}
}
