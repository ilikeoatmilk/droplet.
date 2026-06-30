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

    // macOS routes canvaz://callback here after the user authorizes in the browser.
    func application(_ application: NSApplication, open urls: [URL]) {
        for url in urls where url.scheme == "canvaz" {
            statusBarController?.handleCallbackURL(url)
        }
    }
}
