//  
//  TicketFormatter.swift
//  Help Desk Notepad
//
//  Created by Devon Jackson on 9/23/25.
//

import Foundation
struct TicketFormatter {
    static func formatPhone(_ raw: String) -> String {
        let digits = raw.filter(\.isNumber)
        if digits.count == 5 { return raw.trimmingCharacters(in: .whitespaces) }
        if digits.count == 10 {
            let a = String(digits.prefix(3))
            let b = String(digits.dropFirst(3).prefix(3))
            let c = String(digits.suffix(4))
            return "(\(a)) \(b)-\(c)"
        }
        return raw.trimmingCharacters(in: .whitespaces)
    }
    /// Formats a ticket into a monospaced, aligned, hanging-indent block (wrapped in ```).
    /// - Parameters:
    ///   - fields: [(label,value)] — use "" label to insert a blank spacer line.
    ///   - fillBlanksWithNA: if true, empty values become "N/A" (except labels in `elideIfEmpty`).
    ///   - elideIfEmpty: labels that should be OMITTED entirely when value is empty (e.g., "Student").
    static func formatTicketBlock(
        _ fields: [(label: String, value: String)],
        wrapWidth: Int = 80,
        gapAfterColon: Int = 2,
        wrapInCodeFence: Bool = true,
        fillBlanksWithNA: Bool = true,
        elideIfEmpty: Set<String> = ["Student"]
    ) -> String {
        // Compute alignment column from the labels that will be printed
        let printable = fields.filter { !(elideIfEmpty.contains($0.label) && $0.value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty) }
        let maxLabel = printable.map { $0.label.count }.max() ?? 0
        let valueStart = maxLabel + 1 + gapAfterColon
        let indent = String(repeating: " ", count: valueStart)
        func wrap(_ text: String) -> String {
            // Hanging indent hard-wrap
            let words = text.split(separator: " ", omittingEmptySubsequences: false).map(String.init)
            var lines: [String] = []
            var current = ""
            let maxLen = max(10, wrapWidth)
            for w in words {
                let cand = current.isEmpty ? w : current + " " + w
                if cand.count + valueStart <= maxLen {
                    current = cand
                } else {
                    if !current.isEmpty { lines.append(current) }
                    if w.count + valueStart > maxLen {
                        // break an ultra-long token
                        var i = w.startIndex
                        while i < w.endIndex {
                            let next = w.index(i, offsetBy: max(1, maxLen - valueStart), limitedBy: w.endIndex) ?? w.endIndex
                            lines.append(String(w[i..<next]))
                            i = next
                        }
                        current = ""
                    } else {
                        current = w
                    }
                }
            }
            if !current.isEmpty { lines.append(current) }
            return lines.enumerated().map { $0 == 0 ? $1 : indent + $1 }.joined(separator: "\n")
        }
        let lines: [String] = fields.compactMap { (label, raw) in
            // Spacer row
            if label.isEmpty { return "" }
            let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
            // Omit whole line if configured and empty
            if elideIfEmpty.contains(label), trimmed.isEmpty {
                return nil
            }
            let value = (fillBlanksWithNA && trimmed.isEmpty) ? "N/A" : trimmed
            let padded = label.padding(toLength: maxLabel, withPad: " ", startingAt: 0)
            let head = "\(padded):" + String(repeating: " ", count: gapAfterColon)
            if value.contains("\n") {
                return value
                    .components(separatedBy: .newlines)
                    .enumerated()
                    .map { idx, para in
                        let wrapped = wrap(para)
                        return idx == 0 ? head + wrapped : wrapped
                    }
                    .joined(separator: "\n")
            } else {
                return head + wrap(value)
            }
        }
        let joined = lines.joined(separator: "\n")
            // collapse accidental triple blanks (e.g., spacers around elided rows)
            .replacingOccurrences(of: "\n\n\n+", with: "\n\n", options: .regularExpression)
        return wrapInCodeFence ? "```\n\(joined)\n```" : joined
    }
}









