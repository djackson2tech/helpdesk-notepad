import Foundation
import AppKit
internal import Combine

final class TicketWorkspace: ObservableObject {
    var objectWillChange: ObservableObjectPublisher

    @Published var ticket: Ticket
    @Published var isFloating: Bool = true
    @Published var compactMode: Bool = false
    @Published var opacity: Double
    @Published var wrapEditors: Bool

    private let settings: AppSettings

    init(settings: AppSettings) {
        self.settings = settings
        let technician = TechnicianResolver.resolve()
        ticket = Ticket(technician: technician)
        isFloating = true
        opacity = settings.defaultOpacity
        wrapEditors = settings.wrapEditors
        if !settings.selectedSchool.isEmpty {
            ticket.school = settings.selectedSchool
        }
    }

    func resetTicket() {
        let technician = TechnicianResolver.resolve()
        ticket = Ticket(technician: technician)
        if !settings.selectedSchool.isEmpty {
            ticket.school = settings.selectedSchool
        }
    }

    func applySettings() {
        opacity = settings.defaultOpacity
        wrapEditors = settings.wrapEditors
    }

    func updateSchoolSelection(_ school: String) {
        settings.selectedSchool = school
        ticket.school = school
    }
}
