import Foundation

struct WeightReading: Identifiable, Equatable, Codable {
    let id: UUID
    let weight: Double
    let isStabilized: Bool
    let timestamp: Date

    var personId: UUID?

    init(weight: Double, isStabilized: Bool, timestamp: Date, personId: UUID? = nil) {
        self.id = UUID()
        self.weight = weight
        self.isStabilized = isStabilized
        self.timestamp = timestamp
        self.personId = personId
    }

    var formattedWeight: String {
        String(format: "%.1f", weight)
    }

    var formattedTime: String {
        let formatter = DateFormatter()
        formatter.timeStyle = .medium
        return formatter.string(from: timestamp)
    }
}
