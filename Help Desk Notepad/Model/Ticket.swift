import Foundation

struct Ticket: Identifiable, Codable, Hashable {
    var id = UUID()
    var technician: String
    var caller: String
    var phone: String
    var school: String
    var barcode: String
    var device: String
    var ticketNumber: String
    var student: String
    var issue: String
    var notes: String
    var createdAt: Date

    init(technician: String = TechnicianResolver.resolve(),
         caller: String = "",
         phone: String = "",
         school: String = "",
         barcode: String = "",
         device: String = "",
         ticketNumber: String = "",
         student: String = "",
         issue: String = "",
         notes: String = "",
         createdAt: Date = Date()) {
        self.technician = technician
        self.caller = caller
        self.phone = phone
        self.school = school
        self.barcode = barcode
        self.device = device
        self.ticketNumber = ticketNumber
        self.student = student
        self.issue = issue
        self.notes = notes
        self.createdAt = createdAt
    }

    func updatingCreatedDate() -> Ticket {
        var copy = self
        copy.createdAt = Date()
        return copy
    }

    static var empty: Ticket { Ticket() }
}
