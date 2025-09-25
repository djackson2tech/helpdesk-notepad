import SwiftUI
import AppKit

@main
struct TicketHelperApp: App {
    @StateObject private var settings: AppSettings
    @StateObject private var workspace: TicketWorkspace
    @StateObject private var toastCenter = ToastCenter()
    @StateObject private var dispatcher: ActionDispatcher
    @Environment(\.scenePhase) private var scenePhase

    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    init() {
        let settings = AppSettings()
        let dispatcher = ActionDispatcher()
        _settings = StateObject(wrappedValue: settings)
        _workspace = StateObject(wrappedValue: TicketWorkspace(settings: settings))
        _dispatcher = StateObject(wrappedValue: dispatcher)
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(settings)
                .environmentObject(workspace)
                .environmentObject(toastCenter)
                .environmentObject(dispatcher)
        }
        .onChange(of: scenePhase) { phase in
            if phase == .active {
                dispatcher.registerHotkeys(using: settings)
                appDelegate.bind(settings: settings, dispatcher: dispatcher)
            }
        }
        .onChange(of: settings.hotkeyBindings) { _ in
            dispatcher.registerHotkeys(using: settings)
        }
        .onChange(of: settings.showDockIcon) { _ in
            appDelegate.applyDockVisibility()
        }
        .onChange(of: settings.showMenuBarIcon) { _ in
            appDelegate.applyMenuBarItem()
        }

        .commands {
            CommandGroup(after: .appInfo) {
                Button("New Ticket") { dispatcher.newTicket() }
                    .keyboardShortcut("n", modifiers: [.command, .option])
                Button("Copy") { dispatcher.copyTicket() }
                    .keyboardShortcut(.return, modifiers: [.command])
                Button("Post to Slack") { dispatcher.postToSlack() }
                    .keyboardShortcut("s", modifiers: [.command, .option])
                Button("Always on Top") { dispatcher.toggleFloating() }
                    .keyboardShortcut("t", modifiers: [.command, .option])
                Button("Show TicketHelper") { dispatcher.bringToFront() }
                    .keyboardShortcut("a", modifiers: [.option])
            }
        }

        Settings {
            PreferencesView(toastCenter: toastCenter)
                .environmentObject(settings)
        }
        .windowResizability(.contentSize)
        .defaultSize(width: 620, height: 440)
        .windowStyle(.hiddenTitleBar)
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem?
    private weak var settings: AppSettings?
    private weak var dispatcher: ActionDispatcher?

    func bind(settings: AppSettings, dispatcher: ActionDispatcher) {
        self.settings = settings
        self.dispatcher = dispatcher
        applyDockVisibility()
        applyMenuBarItem()
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        if let settings, let dispatcher {
            bind(settings: settings, dispatcher: dispatcher)
        }
    }

    func applyDockVisibility() {
        guard let settings else { return }
        DispatchQueue.main.async {
            NSApp.setActivationPolicy(settings.showDockIcon ? .regular : .accessory)
        }
    }

    func applyMenuBarItem() {
        guard let settings else { return }
        DispatchQueue.main.async {
            if settings.showMenuBarIcon {
                if self.statusItem == nil {
                    let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
                    item.button?.image = NSImage(systemSymbolName: "note.text", accessibilityDescription: "TicketHelper")
                    item.button?.action = #selector(self.toggleWindow)
                    item.button?.target = self
                    self.statusItem = item
                }
            } else if let item = self.statusItem {
                NSStatusBar.system.removeStatusItem(item)
                self.statusItem = nil
            }
        }
    }

    @objc private func toggleWindow() {
        dispatcher?.bringToFront()
    }
}
