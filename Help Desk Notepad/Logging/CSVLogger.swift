import Foundation

final class CSVLogger {
    static let header = "CompletedCount,Technician,Caller,Phone,School,Barcode,Device,Ticket,Student,Issue,Notes,CreatedAt"

    private let folderURL: URL
    private let fileURL: URL
    private let queue = DispatchQueue(label: "TicketHelper.CSVLogger")

    init(folderURL: URL) {
        self.folderURL = folderURL
        self.fileURL = folderURL.appending(path: "tickets.csv")
    }

    func log(ticket: Ticket, fillBlanksWithNA: Bool, hideEmptyStudent: Bool, completion: @escaping (Result<Int, Error>) -> Void) {
        queue.async {
            do {
                try FileManager.default.createDirectory(at: self.folderURL, withIntermediateDirectories: true)
                var existingLines: [String] = []
                if FileManager.default.fileExists(atPath: self.fileURL.path) {
                    let data = try Data(contentsOf: self.fileURL)
                    if let text = String(data: data, encoding: .utf8) {
                        existingLines = text.components(separatedBy: .newlines).filter { !$0.isEmpty }
                    }
                }
                if existingLines.isEmpty || existingLines.first != CSVLogger.header {
                    existingLines.insert(CSVLogger.header, at: 0)
                }
                let nextCount = CSVLogger.nextCount(from: existingLines)
                let sanitized = self.sanitizedFields(from: ticket, fillBlanksWithNA: fillBlanksWithNA, hideEmptyStudent: hideEmptyStudent)
                let row = (["\(nextCount)"] + sanitized + [Self.isoFormatter.string(from: ticket.createdAt)]).map(CSVLogger.escape).joined(separator: ",")
                var newLines = [existingLines.first ?? CSVLogger.header]
                newLines.append(row)
                if existingLines.count > 1 {
                    newLines.append(contentsOf: existingLines.dropFirst())
                }
                let output = newLines.joined(separator: "\n") + "\n"
                try output.write(to: self.fileURL, atomically: true, encoding: .utf8)
                completion(.success(nextCount))
            } catch {
                completion(.failure(error))
            }
        }
    }

    private func sanitizedFields(from ticket: Ticket, fillBlanksWithNA: Bool, hideEmptyStudent: Bool) -> [String] {
        func sanitize(_ value: String) -> String {
            let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
            if trimmed.isEmpty && fillBlanksWithNA {
                return "N/A"
            }
            return trimmed
        }

        let normalizedStudent = ticket.student.trimmingCharacters(in: .whitespacesAndNewlines)
        let studentField = (hideEmptyStudent && normalizedStudent.isEmpty) ? "" : sanitize(normalizedStudent)
        let issue = ticket.issue.replacingOccurrences(of: "\n", with: " ").trimmingCharacters(in: .whitespacesAndNewlines)
        let notes = ticket.notes.replacingOccurrences(of: "\n", with: " ").trimmingCharacters(in: .whitespacesAndNewlines)

        return [
            sanitize(ticket.technician),
            sanitize(ticket.caller),
            TicketFormatter.formatPhone(ticket.phone),
            sanitize(ticket.school),
            sanitize(ticket.barcode),
            sanitize(ticket.device),
            sanitize(ticket.ticketNumber),
            studentField,
            issue,
            notes
        ]
    }

    private static func nextCount(from lines: [String]) -> Int {
        guard lines.count > 1 else { return 1 }
        for line in lines.dropFirst() {
            let columns = line.split(separator: ",", maxSplits: 1, omittingEmptySubsequences: false)
            if let first = columns.first, let value = Int(first) {
                return value + 1
            }
        }
        return 1
    }

    private static func escape(_ value: String) -> String {
        if value.contains(",") || value.contains("\"") || value.contains("\n") {
            let escaped = value.replacingOccurrences(of: "\"", with: "\"\"")
            return "\"\(escaped)\""
        }
        return value
    }

    private static let isoFormatter: ISO8601DateFormatter = {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return formatter
    }()
}
