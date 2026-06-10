import Foundation

public enum TaskQuadrant: String, Codable, CaseIterable, Equatable, Identifiable {
    case importantUrgent
    case important
    case urgent
    case later

    public var id: String { rawValue }

    public var label: String {
        switch self {
        case .importantUrgent:
            return "Important + Urgent"
        case .important:
            return "Important"
        case .urgent:
            return "Urgent"
        case .later:
            return "Later"
        }
    }
}

public struct TodoItem: Identifiable, Codable, Equatable {
    public var id: UUID
    public var title: String
    public var isCompleted: Bool
    public var isToday: Bool
    public var createdAt: Date
    public var completedAt: Date?
    public var startDate: Date?
    public var endDate: Date?
    public var quadrant: TaskQuadrant
    public var notes: String

    public init(
        id: UUID = UUID(),
        title: String,
        isCompleted: Bool = false,
        isToday: Bool = true,
        createdAt: Date = Date(),
        completedAt: Date? = nil,
        startDate: Date? = nil,
        endDate: Date? = nil,
        quadrant: TaskQuadrant = .later,
        notes: String = ""
    ) {
        self.id = id
        self.title = title
        self.isCompleted = isCompleted
        self.isToday = isToday
        self.createdAt = createdAt
        self.completedAt = completedAt
        self.startDate = startDate
        self.endDate = endDate
        self.quadrant = quadrant
        self.notes = notes
    }

    public var scheduledDate: Date? {
        get {
            guard startDate == endDate else { return nil }
            return startDate
        }
        set {
            startDate = newValue
            endDate = newValue
        }
    }

    enum CodingKeys: String, CodingKey {
        case id
        case title
        case isCompleted
        case isToday
        case createdAt
        case completedAt
        case scheduledDate
        case startDate
        case endDate
        case quadrant
        case notes
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        title = try container.decode(String.self, forKey: .title)
        isCompleted = try container.decode(Bool.self, forKey: .isCompleted)
        isToday = try container.decodeIfPresent(Bool.self, forKey: .isToday) ?? false
        createdAt = try container.decode(Date.self, forKey: .createdAt)
        completedAt = try container.decodeIfPresent(Date.self, forKey: .completedAt)
        let legacyScheduledDate = try container.decodeIfPresent(Date.self, forKey: .scheduledDate)
        startDate = try container.decodeIfPresent(Date.self, forKey: .startDate) ?? legacyScheduledDate
        endDate = try container.decodeIfPresent(Date.self, forKey: .endDate) ?? legacyScheduledDate
        quadrant = try container.decodeIfPresent(TaskQuadrant.self, forKey: .quadrant) ?? .later
        notes = try container.decodeIfPresent(String.self, forKey: .notes) ?? ""
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(title, forKey: .title)
        try container.encode(isCompleted, forKey: .isCompleted)
        try container.encode(isToday, forKey: .isToday)
        try container.encode(createdAt, forKey: .createdAt)
        try container.encodeIfPresent(completedAt, forKey: .completedAt)
        try container.encodeIfPresent(startDate, forKey: .startDate)
        try container.encodeIfPresent(endDate, forKey: .endDate)
        try container.encode(quadrant, forKey: .quadrant)
        try container.encode(notes, forKey: .notes)
    }
}
