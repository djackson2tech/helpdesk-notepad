import SwiftUI

struct FloatingWindowAccessor: NSViewRepresentable {
    @Binding var isFloating: Bool
    var opacity: Double

    func makeNSView(context: Context) -> NSView {
        let view = NSView()
        DispatchQueue.main.async {
            updateWindow(for: view)
        }
        return view
    }

    func updateNSView(_ nsView: NSView, context: Context) {
        updateWindow(for: nsView)
    }

    private func updateWindow(for view: NSView) {
        guard let window = view.window else { return }
        window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        window.isMovableByWindowBackground = true
        window.level = isFloating ? .floating : .normal
        window.alphaValue = opacity
    }
}
