import XCTest
@testable import TodoCore

final class TaskStoreTests: XCTestCase {
    func testLegacyScheduledDateMigratesIntoStartAndEndDate() throws {
        let json = """
        {
          "todos": [{
            "id": "11111111-1111-1111-1111-111111111111",
            "title": "Legacy task",
            "isCompleted": false,
            "isToday": false,
            "createdAt": "2026-06-09T00:00:00Z",
            "scheduledDate": "2026-06-12T00:00:00Z",
            "notes": "old note"
          }],
          "pomodoros": [],
          "preferences": {
            "startupConfirmationEnabled": true,
            "dailyReminderEnabled": false,
            "dailyReminderHour": 9,
            "dailyReminderMinute": 0,
            "focusMinutes": 25,
            "shortBreakMinutes": 5,
            "longBreakMinutes": 15
          }
        }
        """
        let data = try XCTUnwrap(json.data(using: .utf8))
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let snapshot = try decoder.decode(TaskSnapshot.self, from: data)
        let task = try XCTUnwrap(snapshot.todos.first)

        XCTAssertEqual(task.startDate, task.endDate)
        XCTAssertEqual(task.notes, "old note")
        XCTAssertEqual(task.quadrant, .later)
    }

    func testAddCompleteAndFilterTasks() throws {
        let store = TaskStore()
        let id = try XCTUnwrap(store.addTask(title: "Write plan", isToday: true, quadrant: .importantUrgent))

        XCTAssertEqual(store.todayTasks.map(\.id), [id])
        XCTAssertEqual(store.todos.first?.quadrant, .importantUrgent)

        store.setCompleted(id: id, isCompleted: true)

        XCTAssertTrue(store.completedTasks.contains { $0.id == id })
        XCTAssertTrue(store.todayTasks.isEmpty)
    }

    func testEmptyTaskIsIgnored() throws {
        let store = TaskStore()
        let id = store.addTask(title: "   ", isToday: true)

        XCTAssertNil(id)
        XCTAssertTrue(store.todos.isEmpty)
    }

    func testDeletingTaskRemovesItsPomodoros() throws {
        let store = TaskStore()
        let id = try XCTUnwrap(store.addTask(title: "Focus", isToday: true))
        store.recordPomodoro(PomodoroSession(todoID: id, isCompleted: true))

        store.deleteTask(id: id)

        XCTAssertTrue(store.todos.isEmpty)
        XCTAssertTrue(store.pomodoros.isEmpty)
    }

    func testTodayPomodoroCountOnlyIncludesCompletedFocusSessionsToday() throws {
        let calendar = Calendar(identifier: .gregorian)
        let today = Date()
        let yesterday = try XCTUnwrap(calendar.date(byAdding: .day, value: -1, to: today))
        let todoID = UUID()
        let sessions = [
            PomodoroSession(todoID: todoID, startedAt: today, endedAt: today, kind: .focus, isCompleted: true),
            PomodoroSession(todoID: todoID, startedAt: today, endedAt: today, kind: .shortBreak, isCompleted: true),
            PomodoroSession(todoID: todoID, startedAt: yesterday, endedAt: yesterday, kind: .focus, isCompleted: true),
            PomodoroSession(todoID: todoID, startedAt: today, endedAt: nil, kind: .focus, isCompleted: false)
        ]
        let store = TaskStore(snapshot: TaskSnapshot(todos: [], pomodoros: sessions, preferences: .defaults), calendar: calendar)

        XCTAssertEqual(store.todayCompletedPomodoroCount(now: today), 1)
    }

    func testSaveAndLoadRoundTrip() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let jsonStore = LocalJSONStore(fileURL: url)
        let store = TaskStore()
        _ = store.addTask(title: "Persist me", isToday: true)

        try jsonStore.save(snapshot: store.snapshot)
        let loaded = try jsonStore.load()

        XCTAssertEqual(loaded.todos.count, 1)
        XCTAssertEqual(loaded.todos[0].title, "Persist me")
    }

    func testStoreRecordsLastSavedAtAfterSave() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let jsonStore = LocalJSONStore(fileURL: url)
        let store = TaskStore()
        _ = store.addTask(title: "Remember save status", isToday: false)

        store.save(to: jsonStore)

        XCTAssertNil(store.lastErrorMessage)
        XCTAssertNotNil(store.lastSavedAt)
    }

    func testTaskSchedulingAndNotes() throws {
        let store = TaskStore()
        let id = try XCTUnwrap(store.addTask(title: "Plan calendar", isToday: false))
        let date = Date(timeIntervalSince1970: 1_800_000_000)

        store.scheduleTask(id: id, on: date)
        store.updateNotes(id: id, notes: "Drag this into a day.")
        store.updateTitle(id: id, title: "Plan calendar view")

        let task = try XCTUnwrap(store.todos.first { $0.id == id })
        XCTAssertEqual(task.startDate, Calendar.current.startOfDay(for: date))
        XCTAssertEqual(task.endDate, Calendar.current.startOfDay(for: date))
        XCTAssertEqual(task.notes, "Drag this into a day.")
        XCTAssertEqual(task.title, "Plan calendar view")

        store.clearScheduledDate(id: id)
        XCTAssertNil(store.todos.first { $0.id == id }?.startDate)
        XCTAssertNil(store.todos.first { $0.id == id }?.endDate)
    }

    func testUnscheduledScheduledAndCompletedFilters() throws {
        let store = TaskStore()
        let unscheduled = try XCTUnwrap(store.addTask(title: "Inbox", isToday: false))
        let scheduled = try XCTUnwrap(store.addTask(title: "Today", isToday: false))
        let completed = try XCTUnwrap(store.addTask(title: "Done", isToday: false))

        store.scheduleTask(id: scheduled, on: Date())
        store.setCompleted(id: completed, isCompleted: true)

        XCTAssertEqual(store.unscheduledTasks.map(\.id), [unscheduled])
        XCTAssertEqual(store.scheduledTasks.map(\.id), [scheduled])
        XCTAssertEqual(store.completedTasks.map(\.id), [completed])
    }

    func testUpdateDateRangeClampsEndAfterStart() throws {
        let store = TaskStore()
        let id = try XCTUnwrap(store.addTask(title: "Range", isToday: false))
        let later = Date(timeIntervalSince1970: 1_800_200_000)
        let earlier = Date(timeIntervalSince1970: 1_800_000_000)

        store.updateDateRange(id: id, start: later, end: earlier)

        let task = try XCTUnwrap(store.todos.first { $0.id == id })
        XCTAssertEqual(task.startDate, Calendar.current.startOfDay(for: later))
        XCTAssertEqual(task.endDate, Calendar.current.startOfDay(for: later))
    }

    func testUpdatingTaskQuadrant() throws {
        let store = TaskStore()
        let id = try XCTUnwrap(store.addTask(title: "Classify me", isToday: false))

        store.updateQuadrant(id: id, quadrant: .urgent)

        XCTAssertEqual(store.todos.first { $0.id == id }?.quadrant, .urgent)
    }

    func testDuplicateTaskCopiesNotesWithoutSchedule() throws {
        let store = TaskStore()
        let id = try XCTUnwrap(store.addTask(title: "Original", isToday: false))
        let date = Date(timeIntervalSince1970: 1_800_000_000)
        store.updateNotes(id: id, notes: "Keep this note")
        store.updateQuadrant(id: id, quadrant: .important)
        store.scheduleTask(id: id, on: date)
        store.setCompleted(id: id, isCompleted: true)

        let copyID = try XCTUnwrap(store.duplicateTask(id: id))
        let copy = try XCTUnwrap(store.todos.first { $0.id == copyID })

        XCTAssertEqual(copy.title, "Original copy")
        XCTAssertEqual(copy.notes, "Keep this note")
        XCTAssertEqual(copy.quadrant, .important)
        XCTAssertFalse(copy.isCompleted)
        XCTAssertNil(copy.startDate)
        XCTAssertNil(copy.endDate)
    }
}
