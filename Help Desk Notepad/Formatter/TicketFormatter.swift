import Foundation

struct TicketFormatter {
    static func formatPhone(_ input: String) -> String {
        let trimmed = input.trimmingCharacters(in: .whitespacesAndNewlines)
        let digits = trimmed.filter { $0.isNumber }
        if digits.count == 10 {
            let area = digits.prefix(3)
            let exchange = digits.dropFirst(3).prefix(3)
            let line = digits.suffix(4)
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
            let value = field.value.trimmingCharacters(in: .whitespacesAndNewlines)
            if value.isEmpty, elideIfEmpty.contains(label) {
                return nil
            }
            let finalValue = value.isEmpty && fillBlanksWithNA ? "N/A" : value
            return (label, finalValue)
        }
        let maxLabelWidth = normalized.map { $0.0.count }.max() ?? 0
        return normalized.map { label, value in
            let gap = max(0, maxLabelWidth - label.count) + 1
            let padding = String(repeating: " ", count: gap)
            if value.isEmpty {
                return "\(label):\(padding)"
            } else {
                return "\(label):\(padding)\(value)"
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
