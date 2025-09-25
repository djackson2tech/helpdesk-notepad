import SwiftUI
import AppKit

struct WrapAwareTextEditor: NSViewRepresentable {
    @Binding var text: String
    var wrapLines: Bool

    func makeCoordinator() -> Coordinator {
        Coordinator(text: $text)
    }

    func makeNSView(context: Context) -> NSScrollView {
        let scrollView = NSScrollView()
        scrollView.hasVerticalScroller = true
        scrollView.hasHorizontalScroller = !wrapLines
        scrollView.borderType = .bezelBorder
        scrollView.drawsBackground = false

        let textView = NSTextView()
        textView.delegate = context.coordinator
        textView.isRichText = false
        textView.isAutomaticQuoteSubstitutionEnabled = false
        textView.isAutomaticDashSubstitutionEnabled = false
        textView.font = NSFont.monospacedSystemFont(ofSize: 13, weight: .regular)
        textView.textColor = NSColor.labelColor
        textView.backgroundColor = .clear
        textView.textContainerInset = NSSize(width: 8, height: 8)
        scrollView.documentView = textView
        context.coordinator.textView = textView
        updateWrap(for: textView)
        textView.string = text
        return scrollView
    }

    func updateNSView(_ nsView: NSScrollView, context: Context) {
        if let textView = context.coordinator.textView {
            if textView.string != text {
                textView.string = text
            }
            updateWrap(for: textView)
        }
        nsView.hasHorizontalScroller = !wrapLines
    }

    private func updateWrap(for textView: NSTextView) {
        if let container = textView.textContainer {
            if wrapLines {
                container.widthTracksTextView = true
                let width = textView.enclosingScrollView?.contentSize.width ?? textView.bounds.width
                container.containerSize = NSSize(width: width, height: .greatestFiniteMagnitude)
                textView.isHorizontallyResizable = false
            } else {
                container.widthTracksTextView = false
                container.containerSize = NSSize(width: .greatestFiniteMagnitude, height: .greatestFiniteMagnitude)
                textView.isHorizontallyResizable = true
            }
        }
    }

    final class Coordinator: NSObject, NSTextViewDelegate {
        @Binding var text: String
        weak var textView: NSTextView?

        init(text: Binding<String>) {
            _text = text
        }

        func textDidChange(_ notification: Notification) {
            guard let textView = notification.object as? NSTextView else { return }
            text = textView.string
        }
    }
}
