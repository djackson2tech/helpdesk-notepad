import Foundation
import AppKit
import Combine

final class ActionDispatcher: ObservableObject {
    var bringToFront: () -> Void = {}
    var copyTicket: () -> Void = {}
    var postToSlack: () -> Void = {}
    var newTicket: () -> Void = {}
    var toggleFloating: () -> Void = {}

    func registerHotkeys(using settings: AppSettings) {
        GlobalHotkeys.shared.register(bindings: settings.hotkeyBindings) { [weak self] action in
            guard let self else { return }
            DispatchQueue.main.async {
                switch action {
                case .bringToFront:
                    self.bringToFront()
                case .copy:
                    self.copyTicket()
                case .postToSlack:
                    self.postToSlack()
                case .newTicket:
                    self.newTicket()
                case .toggleFloating:
                    self.toggleFloating()
                }
            }
        }
    }
}
