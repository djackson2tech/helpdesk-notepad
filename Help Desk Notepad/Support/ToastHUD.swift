import SwiftUI
internal import Combine

struct ToastMessage: Identifiable, Equatable {
    enum Style {
        case success
        case error
        case info

        var background: Color {
            switch self {
            case .success: return Color.green.opacity(0.85)
            case .error: return Color.red.opacity(0.85)
            case .info: return Color.blue.opacity(0.85)
            }
        }

        var symbolName: String {
            switch self {
            case .success: return "checkmark.circle.fill"
            case .error: return "xmark.octagon.fill"
            case .info: return "info.circle.fill"
            }
        }
    }

    let id = UUID()
    let text: String
    let style: Style
    let duration: TimeInterval
}

final class ToastCenter: ObservableObject {
    @Published private(set) var message: ToastMessage?
    private var timer: Timer?

    func show(_ text: String, style: ToastMessage.Style, duration: TimeInterval = 2.0) {
        DispatchQueue.main.async {
            self.message = ToastMessage(text: text, style: style, duration: duration)
            self.timer?.invalidate()
            self.timer = Timer.scheduledTimer(withTimeInterval: duration, repeats: false) { _ in
                self.dismiss()
            }
        }
    }

    func dismiss() {
        DispatchQueue.main.async {
            self.timer?.invalidate()
            self.timer = nil
            withAnimation { self.message = nil }
        }
    }
}

struct ToastHUD: View {
    let message: ToastMessage

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: message.style.symbolName)
                .foregroundStyle(.white)
            Text(message.text)
                .foregroundStyle(.white)
                .font(.system(.headline, design: .rounded))
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 12)
        .background(message.style.background)
        .clipShape(Capsule())
        .shadow(radius: 8)
        .transition(.opacity.combined(with: .scale))
    }
}
