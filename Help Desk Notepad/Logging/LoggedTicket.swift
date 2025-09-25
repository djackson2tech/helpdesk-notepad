import Foundation

struct LoggedTicket: Codable, Identifiable {
    var id: UUID { UUID() }
    var completedCount: Int
    var technician: String
    var caller: String
    var phone: String
    var school: String
    var barcode: String
    var device: String
    var ticket: String
    var student: String
    var issue: String
    var notes: String
    var createdAt: Date

    init?(columns: [String]) {
        guard columns.count >= 12 else { return nil }
        guard let count = Int(columns[0]) else { return nil }
        completedCount = count
        technician = columns[1]
        caller = columns[2]
        phone = columns[3]
        school = columns[4]
        barcode = columns[5]
        device = columns[6]
        ticket = columns[7]
        student = columns[8]
        issue = columns[9]
        notes = columns[10]
        if let date = ISO8601DateFormatter().date(from: columns[11]) {
            createdAt = date
        } else {
            createdAt = Date()
        }
    }

    func toCSVRow() -> String {
        let values: [String] = ["\(completedCount)", technician, caller, phone, school, barcode, device, ticket, student, issue, notes, ISO8601DateFormatter().string(from: createdAt)]
        return values.map(LoggedTicket.escape).joined(separator: ",")
    }

    private static func escape(_ value: String) -> String {
        if value.contains(",") || value.contains("\"") || value.contains("\n") {
            let escaped = value.replacingOccurrences(of: "\"", with: "\"\"")
            return "\"\(escaped)\""
        }
        return value
    }
}
