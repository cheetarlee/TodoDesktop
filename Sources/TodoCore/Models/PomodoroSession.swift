import Foundation

public enum PomodoroKind: String, Codable, Equatable, CaseIterable {
    case focus
    case shortBreak
    case longBreak
}

public struct PomodoroSession: Identifiable, Codable, Equatable {
    public var id: UUID
    public var todoID: UUID
    public var startedAt: Date
    public var endedAt: Date?
    public var kind: PomodoroKind
    public var isCompleted: Bool

    public init(
        id: UUID = UUID(),
        todoID: UUID,
        startedAt: Date = Date(),
        endedAt: Date? = nil,
        kind: PomodoroKind = .focus,
        isCompleted: Bool = false
    ) {
        self.id = id
        self.todoID = todoID
        self.startedAt = startedAt
        self.endedAt = endedAt
        self.kind = kind
        self.isCompleted = isCompleted
    }
}
