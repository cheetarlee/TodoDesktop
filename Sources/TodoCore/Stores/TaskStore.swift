import Combine
import Foundation

public struct TaskSnapshot: Codable, Equatable {
    public var todos: [TodoItem]
    public var pomodoros: [PomodoroSession]
    public var preferences: ReminderPreferences

    public init(todos: [TodoItem], pomodoros: [PomodoroSession], preferences: ReminderPreferences) {
        self.todos = todos
        self.pomodoros = pomodoros
        self.preferences = preferences
    }

    public static let empty = TaskSnapshot(todos: [], pomodoros: [], preferences: .defaults)
}

public final class TaskStore: ObservableObject {
    @Published public private(set) var todos: [TodoItem]
    @Published public private(set) var pomodoros: [PomodoroSession]
    @Published public var preferences: ReminderPreferences
    @Published public private(set) var lastErrorMessage: String?
    @Published public private(set) var lastSavedAt: Date?

    private let calendar: Calendar

    public init(snapshot: TaskSnapshot = .empty, calendar: Calendar = .current) {
        self.todos = snapshot.todos
        self.pomodoros = snapshot.pomodoros
        self.preferences = snapshot.preferences
        self.calendar = calendar
    }

    public var snapshot: TaskSnapshot {
        TaskSnapshot(todos: todos, pomodoros: pomodoros, preferences: preferences)
    }

    public var todayTasks: [TodoItem] {
        let calendar = calendar
        return todos.filter { task in
            guard !task.isCompleted else { return false }
            if let startDate = task.startDate {
                return calendar.isDateInToday(startDate)
            }
            return task.isToday
        }
    }

    public var completedTasks: [TodoItem] {
        todos.filter(\.isCompleted)
    }

    public var unscheduledTasks: [TodoItem] {
        todos.filter { !$0.isCompleted && $0.startDate == nil && $0.endDate == nil }
    }

    public var scheduledTasks: [TodoItem] {
        todos.filter { !$0.isCompleted && ($0.startDate != nil || $0.endDate != nil) }
    }

    @discardableResult
    public func addTask(title: String, isToday: Bool, quadrant: TaskQuadrant = .later) -> UUID? {
        let trimmedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedTitle.isEmpty else { return nil }

        let item = TodoItem(title: trimmedTitle, isToday: isToday, quadrant: quadrant)
        todos.insert(item, at: 0)
        return item.id
    }

    public func deleteTask(id: UUID) {
        todos.removeAll { $0.id == id }
        pomodoros.removeAll { $0.todoID == id }
    }

    public func setCompleted(id: UUID, isCompleted: Bool) {
        guard let index = todos.firstIndex(where: { $0.id == id }) else { return }
        todos[index].isCompleted = isCompleted
        todos[index].completedAt = isCompleted ? Date() : nil
    }

    public func setToday(id: UUID, isToday: Bool) {
        guard let index = todos.firstIndex(where: { $0.id == id }) else { return }
        todos[index].isToday = isToday
    }

    public func scheduleTask(id: UUID, on date: Date) {
        let normalizedDate = calendar.startOfDay(for: date)
        updateDateRange(id: id, start: normalizedDate, end: normalizedDate)
    }

    public func clearScheduledDate(id: UUID) {
        clearDateRange(id: id)
    }

    public func updateDateRange(id: UUID, start: Date?, end: Date?) {
        guard let index = todos.firstIndex(where: { $0.id == id }) else { return }
        let normalizedStart = start.map { calendar.startOfDay(for: $0) }
        let normalizedEnd = end.map { calendar.startOfDay(for: $0) }

        switch (normalizedStart, normalizedEnd) {
        case let (.some(startDate), .some(endDate)):
            todos[index].startDate = startDate
            todos[index].endDate = max(startDate, endDate)
        case let (.some(startDate), .none):
            todos[index].startDate = startDate
            todos[index].endDate = startDate
        case let (.none, .some(endDate)):
            todos[index].startDate = endDate
            todos[index].endDate = endDate
        case (.none, .none):
            todos[index].startDate = nil
            todos[index].endDate = nil
        }

        todos[index].isToday = todos[index].startDate.map(calendar.isDateInToday(_:)) ?? false
    }

    public func clearDateRange(id: UUID) {
        guard let index = todos.firstIndex(where: { $0.id == id }) else { return }
        todos[index].startDate = nil
        todos[index].endDate = nil
        todos[index].isToday = false
    }

    public func updateTitle(id: UUID, title: String) {
        let trimmedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedTitle.isEmpty, let index = todos.firstIndex(where: { $0.id == id }) else { return }
        todos[index].title = trimmedTitle
    }

    public func updateNotes(id: UUID, notes: String) {
        guard let index = todos.firstIndex(where: { $0.id == id }) else { return }
        todos[index].notes = notes
    }

    public func updateQuadrant(id: UUID, quadrant: TaskQuadrant) {
        guard let index = todos.firstIndex(where: { $0.id == id }) else { return }
        todos[index].quadrant = quadrant
    }

    @discardableResult
    public func duplicateTask(id: UUID) -> UUID? {
        guard let task = todos.first(where: { $0.id == id }) else { return nil }

        let copy = TodoItem(
            title: "\(task.title) copy",
            isCompleted: false,
            isToday: false,
            quadrant: task.quadrant,
            notes: task.notes
        )
        todos.insert(copy, at: 0)
        return copy.id
    }

    public func updatePreferences(_ preferences: ReminderPreferences) {
        self.preferences = preferences
    }

    public func recordPomodoro(_ session: PomodoroSession) {
        pomodoros.append(session)
    }

    public func todayCompletedPomodoroCount(now: Date = Date()) -> Int {
        pomodoros.filter { session in
            session.kind == .focus &&
            session.isCompleted &&
            calendar.isDate(session.endedAt ?? session.startedAt, inSameDayAs: now)
        }.count
    }

    public func load(from store: LocalJSONStore) {
        do {
            let loaded = try store.load()
            todos = loaded.todos
            pomodoros = loaded.pomodoros
            preferences = loaded.preferences
            lastErrorMessage = nil
        } catch {
            lastErrorMessage = "Could not load saved tasks."
        }
    }

    public func save(to store: LocalJSONStore) {
        do {
            try store.save(snapshot: snapshot)
            lastErrorMessage = nil
            lastSavedAt = Date()
        } catch {
            lastErrorMessage = "Could not save tasks."
        }
    }
}
