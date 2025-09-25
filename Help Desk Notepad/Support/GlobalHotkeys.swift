import Foundation
import AppKit
import Carbon

enum HotkeyAction: String, CaseIterable, Identifiable, Codable {
    case bringToFront
    case copy
    case postToSlack
    case newTicket
    case toggleFloating

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .bringToFront: return "Bring to Front"
        case .copy: return "Copy"
        case .postToSlack: return "Post to Slack"
        case .newTicket: return "New Ticket"
        case .toggleFloating: return "Toggle Always on Top"
        }
    }

    static var defaultBindings: [HotkeyAction: HotkeyBinding] {
        [
            .bringToFront: HotkeyBinding(keyCode: UInt32(kVK_ANSI_A), modifiers: [.option]),
            .copy: HotkeyBinding(keyCode: UInt32(kVK_Return), modifiers: [.command]),
            .postToSlack: HotkeyBinding(keyCode: UInt32(kVK_ANSI_S), modifiers: [.command, .option]),
            .newTicket: HotkeyBinding(keyCode: UInt32(kVK_ANSI_N), modifiers: [.command, .option]),
            .toggleFloating: HotkeyBinding(keyCode: UInt32(kVK_ANSI_T), modifiers: [.command, .option])
        ]
    }
}

struct HotkeyBinding: Codable, Hashable {
    var keyCode: UInt32
    var modifiers: NSEvent.ModifierFlags
    var display: String

    init(keyCode: UInt32, modifiers: NSEvent.ModifierFlags, display: String? = nil) {
        self.keyCode = keyCode
        self.modifiers = modifiers.intersection([.command, .option, .control, .shift])
        self.display = display ?? HotkeyBinding.displayString(for: keyCode, modifiers: self.modifiers, characters: nil)
    }

    init(event: NSEvent) {
        let filteredMods = event.modifierFlags.intersection([.command, .option, .control, .shift])
        self.init(keyCode: UInt32(event.keyCode), modifiers: filteredMods, display: HotkeyBinding.displayString(for: UInt32(event.keyCode), modifiers: filteredMods, characters: event.charactersIgnoringModifiers))
    }

    enum CodingKeys: String, CodingKey {
        case keyCode
        case modifiers
        case display
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        keyCode = try container.decode(UInt32.self, forKey: .keyCode)
        let raw = try container.decode(UInt.self, forKey: .modifiers)
        modifiers = NSEvent.ModifierFlags(rawValue: raw)
        display = try container.decode(String.self, forKey: .display)
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(keyCode, forKey: .keyCode)
        try container.encode(modifiers.rawValue, forKey: .modifiers)
        try container.encode(display, forKey: .display)
    }

    var carbonModifiers: UInt32 {
        var result: UInt32 = 0
        if modifiers.contains(.command) { result |= UInt32(cmdKey) }
        if modifiers.contains(.option) { result |= UInt32(optionKey) }
        if modifiers.contains(.control) { result |= UInt32(controlKey) }
        if modifiers.contains(.shift) { result |= UInt32(shiftKey) }
        return result
    }

    static func displayString(for keyCode: UInt32, modifiers: NSEvent.ModifierFlags, characters: String?) -> String {
        var parts: [String] = []
        if modifiers.contains(.control) { parts.append("⌃") }
        if modifiers.contains(.option) { parts.append("⌥") }
        if modifiers.contains(.shift) { parts.append("⇧") }
        if modifiers.contains(.command) { parts.append("⌘") }
        let keyName: String
        if let characters = characters, !characters.isEmpty {
            keyName = characters.uppercased()
        } else {
            keyName = keyCodeDisplay(keyCode) ?? "KeyCode \(keyCode)"
        }
        parts.append(keyName)
        return parts.joined()
    }

    private static func keyCodeDisplay(_ keyCode: UInt32) -> String? {
        switch Int(keyCode) {
        case kVK_Return: return "↩"
        case kVK_Space: return "Space"
        case kVK_Delete: return "⌫"
        case kVK_Escape: return "⎋"
        case kVK_Tab: return "⇥"
        case kVK_ANSI_A...kVK_ANSI_Z:
            let scalar = UnicodeScalar(UInt8(keyCode - UInt32(kVK_ANSI_A) + 65))
            return scalar.map { String($0) }
        case kVK_ANSI_0...kVK_ANSI_9:
            let scalar = UnicodeScalar(UInt8(keyCode - UInt32(kVK_ANSI_0) + 48))
            return scalar.map { String($0) }
        default:
            return nil
        }
    }

    static func == (lhs: HotkeyBinding, rhs: HotkeyBinding) -> Bool {
        lhs.keyCode == rhs.keyCode && lhs.modifiers == rhs.modifiers && lhs.display == rhs.display
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(keyCode)
        hasher.combine(modifiers.rawValue)
        hasher.combine(display)
    }
}

typealias HotkeyHandler = (HotkeyAction) -> Void

final class GlobalHotkeys {
    static let shared = GlobalHotkeys()

    private var hotkeyRefs: [EventHotKeyRef] = []
    private var handler: HotkeyHandler?
    private var idToAction: [UInt32: HotkeyAction] = [:]
    private var eventHandlerInstalled = false

    private init() {}

    func register(bindings: [HotkeyAction: HotkeyBinding], handler: @escaping HotkeyHandler) {
        unregister()
        self.handler = handler
        idToAction.removeAll()

        if !eventHandlerInstalled {
            var eventType = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
            InstallEventHandler(GetApplicationEventTarget(), { _, eventRef, _ in
                return GlobalHotkeys.shared.handleHotkey(eventRef: eventRef)
            }, 1, &eventType, nil, nil)
            eventHandlerInstalled = true
        }

        for (index, action) in HotkeyAction.allCases.enumerated() {
            guard let binding = bindings[action] else { continue }
            var hotkeyRef: EventHotKeyRef?
            var hotkeyID = EventHotKeyID(signature: OSType(0x54484b59), id: UInt32(index))
            let status = RegisterEventHotKey(binding.keyCode, binding.carbonModifiers, hotkeyID, GetApplicationEventTarget(), 0, &hotkeyRef)
            if status == noErr, let ref = hotkeyRef {
                hotkeyRefs.append(ref)
                idToAction[hotkeyID.id] = action
            } else {
                NSLog("TicketHelper: Failed to register hotkey for \(action.displayName)")
            }
        }
    }

    private func handleHotkey(eventRef: EventRef?) -> OSStatus {
        guard let eventRef = eventRef else { return noErr }
        var hotkeyID = EventHotKeyID()
        GetEventParameter(eventRef, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID), nil, MemoryLayout<EventHotKeyID>.size, nil, &hotkeyID)
        if let action = idToAction[hotkeyID.id] {
            handler?(action)
        }
        return noErr
    }

    func unregister() {
        for ref in hotkeyRefs {
            UnregisterEventHotKey(ref)
        }
        hotkeyRefs.removeAll()
        handler = nil
        idToAction.removeAll()
    }
}
