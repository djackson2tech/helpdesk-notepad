import Foundation
import AppKit
import Combine

final class AppSettings: ObservableObject {
    enum Keys {
        static let slackWebhookURL = "slackWebhookURL"
        static let fillNA = "fillNA"
        static let hideEmptyStudent = "hideEmptyStudent"
        static let showDockIcon = "showDockIcon"
        static let showMenuBarIcon = "showMenuBarIcon"
        static let logFolderBookmark = "logFolderBookmark"
        static let defaultOpacity = "defaultOpacity"
        static let wrapEditors = "wrapEditors"
        static let autoPaste = "autoPaste"
        static let selectedSchool = "selectedSchool"
        static let schoolOverride = "schoolOverride"
        static let hotkeys = "hotkeys"
    }

    @Published var slackWebhookURL: String {
        didSet { UserDefaults.standard.set(slackWebhookURL, forKey: Keys.slackWebhookURL) }
    }

    @Published var fillBlanksWithNA: Bool {
        didSet { UserDefaults.standard.set(fillBlanksWithNA, forKey: Keys.fillNA) }
    }

    @Published var hideEmptyStudent: Bool {
        didSet { UserDefaults.standard.set(hideEmptyStudent, forKey: Keys.hideEmptyStudent) }
    }

    @Published var showDockIcon: Bool {
        didSet { UserDefaults.standard.set(showDockIcon, forKey: Keys.showDockIcon) }
    }

    @Published var showMenuBarIcon: Bool {
        didSet { UserDefaults.standard.set(showMenuBarIcon, forKey: Keys.showMenuBarIcon) }
    }

    @Published var defaultOpacity: Double {
        didSet { UserDefaults.standard.set(defaultOpacity, forKey: Keys.defaultOpacity) }
    }

    @Published var wrapEditors: Bool {
        didSet { UserDefaults.standard.set(wrapEditors, forKey: Keys.wrapEditors) }
    }

    @Published var autoPasteEnabled: Bool {
        didSet { UserDefaults.standard.set(autoPasteEnabled, forKey: Keys.autoPaste) }
    }

    @Published var selectedSchool: String {
        didSet { UserDefaults.standard.set(selectedSchool, forKey: Keys.selectedSchool) }
    }

    @Published var schoolOverride: [String]? {
        didSet {
            if let override = schoolOverride, let data = try? JSONEncoder().encode(override) {
                UserDefaults.standard.set(data, forKey: Keys.schoolOverride)
            } else {
                UserDefaults.standard.removeObject(forKey: Keys.schoolOverride)
            }
        }
    }

    @Published var hotkeyBindings: [HotkeyAction: HotkeyBinding] {
        didSet {
            do {
                let data = try JSONEncoder().encode(HotkeyBindingContainer(bindings: hotkeyBindings))
                UserDefaults.standard.set(data, forKey: Keys.hotkeys)
            } catch {
                NSLog("TicketHelper: Failed saving hotkeys: \(error)")
            }
        }
    }

    let defaultSchools: [String] = [
        "Smithfield High",
        "Windsor High",
        "Smithfield Middle",
        "Georgie D. Tyler Middle",
        "Carrollton Elementary",
        "Hardy Elementary",
        "Westside Elementary",
        "Windsor Elementary",
        "Carrsville Elementary",
        "Isle of Wight Career Center"
    ]

    var logFolderURL: URL {
        if let data = UserDefaults.standard.data(forKey: Keys.logFolderBookmark) {
            var isStale = false
            if let url = try? URL(resolvingBookmarkData: data, options: [.withSecurityScope], relativeTo: nil, bookmarkDataIsStale: &isStale) {
                if isStale {
                    _ = url.startAccessingSecurityScopedResource()
                    updateLogFolder(url)
                    return url
                }
                return url
            }
        }
        let defaultURL = FileManager.default.homeDirectoryForCurrentUser
            .appending(path: "Documents")
            .appending(path: "TicketHelper", directoryHint: .isDirectory)
        return defaultURL
    }

    init() {
        let defaults = UserDefaults.standard
        slackWebhookURL = defaults.string(forKey: Keys.slackWebhookURL) ?? "SLACK_WEBHOOK_URL_HERE"
        fillBlanksWithNA = defaults.object(forKey: Keys.fillNA) as? Bool ?? true
        hideEmptyStudent = defaults.object(forKey: Keys.hideEmptyStudent) as? Bool ?? true
        showDockIcon = defaults.object(forKey: Keys.showDockIcon) as? Bool ?? true
        showMenuBarIcon = defaults.object(forKey: Keys.showMenuBarIcon) as? Bool ?? false
        defaultOpacity = defaults.object(forKey: Keys.defaultOpacity) as? Double ?? 1.0
        wrapEditors = defaults.object(forKey: Keys.wrapEditors) as? Bool ?? true
        autoPasteEnabled = defaults.object(forKey: Keys.autoPaste) as? Bool ?? false
        selectedSchool = defaults.string(forKey: Keys.selectedSchool) ?? ""
        if let data = defaults.data(forKey: Keys.schoolOverride) {
            schoolOverride = try? JSONDecoder().decode([String].self, from: data)
        } else {
            schoolOverride = nil
        }
        if let data = defaults.data(forKey: Keys.hotkeys),
           let container = try? JSONDecoder().decode(HotkeyBindingContainer.self, from: data) {
            hotkeyBindings = container.bindings
        } else {
            hotkeyBindings = HotkeyAction.defaultBindings
        }
        ensureDefaultLogFolder()
    }

    func updateLogFolder(_ url: URL) {
        do {
            let data = try url.bookmarkData(options: [.withSecurityScope], includingResourceValuesForKeys: nil, relativeTo: nil)
            UserDefaults.standard.set(data, forKey: Keys.logFolderBookmark)
        } catch {
            NSLog("TicketHelper: Failed storing bookmark: \(error)")
        }
    }

    func ensureDefaultLogFolder() {
        let url = logFolderURL
        do {
            try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        } catch {
            NSLog("TicketHelper: Unable to create log folder at \(url.path): \(error)")
        }
    }

    var availableSchools: [String] {
        schoolOverride ?? defaultSchools
    }
}

private struct HotkeyBindingContainer: Codable {
    var bindings: [HotkeyAction: HotkeyBinding]
}
