import Foundation

enum TechnicianResolver {
    static func resolve() -> String {
        let fullName = NSFullUserName()
        if !fullName.isEmpty, fullName.lowercased() != "unknown" {
            return fullName
        }
        let shortName = NSUserName()
        if !shortName.isEmpty {
            return shortName
        }
        return "N/A"
    }
}
