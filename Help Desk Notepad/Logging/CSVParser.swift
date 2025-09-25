import Foundation

enum CSVParser {
    static func parse(line: String) -> [String] {
        var values: [String] = []
        var current = ""
        var insideQuotes = false
        var index = line.startIndex
        while index < line.endIndex {
            let char = line[index]
            if char == "\"" {
                let nextIndex = line.index(after: index)
                if insideQuotes, nextIndex < line.endIndex, line[nextIndex] == "\"" {
                    current.append("\"")
                    index = line.index(after: nextIndex)
                } else {
                    insideQuotes.toggle()
                    index = nextIndex
                }
            } else if char == "," && !insideQuotes {
                values.append(current)
                current.removeAll(keepingCapacity: true)
                index = line.index(after: index)
            } else {
                current.append(char)
                index = line.index(after: index)
            }
        }
        values.append(current)
        return values
    }
}
