import SwiftUI

struct Person: Identifiable, Codable, Equatable {
    let id: UUID
    var name: String
    var colorName: String

    init(id: UUID = UUID(), name: String, colorName: String) {
        self.id = id
        self.name = name
        self.colorName = colorName
    }

    var color: Color {
        switch colorName {
        case "blue":   return .blue
        case "green":  return .green
        case "orange": return .orange
        case "pink":   return .pink
        case "purple": return .purple
        case "yellow": return .yellow
        default:       return .gray
        }
    }

    static let colorOptions = ["blue", "green", "orange", "pink", "purple", "yellow"]
}

class PersonStore {
    private let key = "people_list"

    func save(_ people: [Person]) {
        guard let data = try? JSONEncoder().encode(people) else { return }
        UserDefaults.standard.set(data, forKey: key)
    }

    func load() -> [Person] {
        guard
            let data = UserDefaults.standard.data(forKey: key),
            let people = try? JSONDecoder().decode([Person].self, from: data)
        else { return [] }
        return people
    }
}
