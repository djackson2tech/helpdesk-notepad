import SwiftUI
import AppKit

struct HotkeyCaptureField: NSViewRepresentable {
    @Binding var binding: HotkeyBinding

    func makeCoordinator() -> Coordinator {
        Coordinator(binding: $binding)
    }

    func makeNSView(context: Context) -> HotkeyTextField {
        let field = HotkeyTextField()
        field.stringValue = binding.display
        field.isEditable = false
        field.isBordered = true
        field.focusRingType = .default
        field.delegate = context.coordinator
        field.coordinator = context.coordinator
        return field
    }

    func updateNSView(_ nsView: HotkeyTextField, context: Context) {
        if nsView.stringValue != binding.display {
            nsView.stringValue = binding.display
        }
    }

    final class Coordinator: NSObject, NSTextFieldDelegate {
        @Binding var binding: HotkeyBinding

        init(binding: Binding<HotkeyBinding>) {
            _binding = binding
        }

        func textFieldDidBeginEditing(_ notification: Notification) {}

        func updateBinding(with event: NSEvent) {
            binding = HotkeyBinding(event: event)
        }
    }

    final class HotkeyTextField: NSTextField {
        weak var coordinator: Coordinator?

        override var acceptsFirstResponder: Bool { true }

        override func keyDown(with event: NSEvent) {
            guard let coordinator else { return }
            coordinator.updateBinding(with: event)
            stringValue = coordinator.binding.display
        }

        override func becomeFirstResponder() -> Bool {
            let result = super.becomeFirstResponder()
            currentEditor()?.selectedRange = NSRange(location: stringValue.count, length: 0)
            return result
        }
    }
}
