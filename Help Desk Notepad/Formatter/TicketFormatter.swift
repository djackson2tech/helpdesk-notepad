import Foundation

struct TicketFormatter {
    static func formatPhone(_ input: String) -> String {
        let trimmed = input.trimmingCharacters(in: .whitespacesAndNewlines)
        let digits = trimmed.filter { $0.isNumber }
        if digits.count == 10 {
            let area = String(digits.prefix(3))
            let exchange = String(digits.dropFirst(3).prefix(3))
            let line = String(digits.suffix(4))
            return "(\(area)) \(exchange)-\(line)"
        }
        if digits.count == 5 && trimmed.count == 5 {
            return trimmed
        }
        return trimmed
    }

    static func formatSingleLineFieldsAligned(_ fields: [(label: String, value: String)], fillBlanksWithNA: Bool, elideIfEmpty: Set<String>) -> String {
        let normalized = fields.compactMap { field -> (String, String)? in
            let label = field.label
            guard !label.isEmpty else { return nil }

            let trimmedValue = field.value.trimmingCharacters(in: .whitespacesAndNewlines)
            if trimmedValue.isEmpty, elideIfEmpty.contains(label) {
                return nil
            }
            return (label, trimmedValue)
        }

        let maxLabelWidth = normalized.map { $0.0.count }.max() ?? 0

        return normalized.map { label, rawValue in
            let paddedLabel = label.padding(toLength: maxLabelWidth, withPad: " ", startingAt: 0)
            let value = rawValue.isEmpty ? (fillBlanksWithNA ? "N/A" : "") : rawValue
            if value.isEmpty {
                return "\(paddedLabel):"
            } else {
                return "\(paddedLabel): \(value)"
            }
        }.joined(separator: "\n")
    }

    static func formatParagraph(label: String, text: String, indent: Int = 4) -> String {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let indentString = String(repeating: " ", count: indent)
        if trimmed.isEmpty {
            return "\(label):\n"
        }
        let lines = trimmed.components(separatedBy: .newlines)
        let body = lines.map { indentString + $0 }.joined(separator: "\n")
        return "\(label):\n\(body)"
    }

    static func formatTicketBlock(ticket: Ticket, fillBlanksWithNA: Bool, elideIfEmpty: Set<String>, wrapInCodeFence: Bool) -> String {
        let fields: [(String, String)] = [
            ("Technician", ticket.technician),
            ("Caller", ticket.caller),
            ("Phone#", formatPhone(ticket.phone)),
            ("School", ticket.school),
            ("Barcode", ticket.barcode),
            ("Device", ticket.device),
            ("Ticket#", ticket.ticketNumber),
            ("Student", ticket.student)
        ]

        let aligned = formatSingleLineFieldsAligned(fields, fillBlanksWithNA: fillBlanksWithNA, elideIfEmpty: elideIfEmpty)
        let issueParagraph = formatParagraph(label: "Issue", text: ticket.issue)
        let notesParagraph = formatParagraph(label: "Notes", text: ticket.notes)
        var components = [aligned, issueParagraph, notesParagraph]
        let body = components.joined(separator: "\n\n")
        if wrapInCodeFence {
            return "```\n\(body)\n```"
        } else {
            return body
        }
    }
}
