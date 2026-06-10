# macOS Todo App Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build a native macOS personal todo app with local persistence, Pomodoro tracking, startup daily confirmation, and fixed-time daily reminders.

**Architecture:** Use a SwiftPM package with an executable SwiftUI macOS app and a separate library target for models, stores, timer logic, and notification scheduling. Keep business logic testable with `swift test`; keep UI thin and driven by observable store state.

**Tech Stack:** Swift 5.8, SwiftUI, AppKit, UserNotifications, XCTest, local JSON persistence.

---

## File Map

- Create `Package.swift`: SwiftPM package definition for app, library, and tests.
- Create `Sources/TodoApp/App/TodoApplication.swift`: SwiftUI app scene.
- Create `Sources/TodoCore/Models/TodoItem.swift`: todo model.
- Create `Sources/TodoCore/Models/PomodoroSession.swift`: Pomodoro model.
- Create `Sources/TodoCore/Models/ReminderPreferences.swift`: reminder and timer preferences.
- Create `Sources/TodoCore/Stores/TaskStore.swift`: observable app state and task operations.
- Create `Sources/TodoCore/Stores/LocalJSONStore.swift`: load/save JSON file.
- Create `Sources/TodoCore/Services/PomodoroTimer.swift`: timer state machine.
- Create `Sources/TodoCore/Services/NotificationScheduler.swift`: local notification wrapper.
- Create `Sources/TodoApp/Views/ContentView.swift`: root three-column layout.
- Create `Sources/TodoApp/Views/SidebarView.swift`: Today, All, Completed navigation.
- Create `Sources/TodoApp/Views/TaskListView.swift`: quick add, list, complete/delete.
- Create `Sources/TodoApp/Views/FocusPanelView.swift`: selected task, Pomodoro controls, reminders.
- Create `Sources/TodoApp/Views/DailyConfirmationView.swift`: launch confirmation sheet.
- Create `Tests/TodoCoreTests/TaskStoreTests.swift`: task and persistence behavior.
- Create `Tests/TodoCoreTests/PomodoroTimerTests.swift`: Pomodoro state behavior.
- Create `Tests/TodoCoreTests/ReminderPreferencesTests.swift`: preference defaults and coding.
- Create `script/build_and_run.sh`: build and run helper.
- Create `.codex/environments/environment.toml`: Codex run-button environment.

## Task 1: SwiftPM Scaffold

**Files:**
- Create: `Package.swift`
- Create: `Sources/TodoApp/App/TodoApplication.swift`
- Create: `Sources/TodoCore/TodoCore.swift`
- Create: `Tests/TodoCoreTests/SmokeTests.swift`

- [ ] **Step 1: Create the package manifest**

```swift
// swift-tools-version: 5.8
import PackageDescription

let package = Package(
    name: "TodoDesktop",
    platforms: [.macOS(.v13)],
    products: [
        .executable(name: "TodoDesktop", targets: ["TodoApp"]),
        .library(name: "TodoCore", targets: ["TodoCore"])
    ],
    targets: [
        .executableTarget(name: "TodoApp", dependencies: ["TodoCore"]),
        .target(name: "TodoCore"),
        .testTarget(name: "TodoCoreTests", dependencies: ["TodoCore"])
    ]
)
```

- [ ] **Step 2: Add the minimal SwiftUI app**

```swift
import SwiftUI

@main
struct TodoApplication: App {
    var body: some Scene {
        WindowGroup {
            Text("TodoDesktop")
                .frame(minWidth: 900, minHeight: 560)
        }
    }
}
```

- [ ] **Step 3: Add a core smoke symbol and test**

```swift
public enum TodoCore {
    public static let name = "TodoCore"
}
```

```swift
import XCTest
@testable import TodoCore

final class SmokeTests: XCTestCase {
    func testCoreName() {
        XCTAssertEqual(TodoCore.name, "TodoCore")
    }
}
```

- [ ] **Step 4: Verify**

Run: `swift test`

Expected: all tests pass.

## Task 2: Models

**Files:**
- Create: `Sources/TodoCore/Models/TodoItem.swift`
- Create: `Sources/TodoCore/Models/PomodoroSession.swift`
- Create: `Sources/TodoCore/Models/ReminderPreferences.swift`
- Create: `Tests/TodoCoreTests/ReminderPreferencesTests.swift`

- [ ] **Step 1: Add model code**

```swift
import Combine
import Foundation

public struct TodoItem: Identifiable, Codable, Equatable {
    public var id: UUID
    public var title: String
    public var isCompleted: Bool
    public var isToday: Bool
    public var createdAt: Date
    public var completedAt: Date?

    public init(id: UUID = UUID(), title: String, isCompleted: Bool = false, isToday: Bool = true, createdAt: Date = Date(), completedAt: Date? = nil) {
        self.id = id
        self.title = title
        self.isCompleted = isCompleted
        self.isToday = isToday
        self.createdAt = createdAt
        self.completedAt = completedAt
    }
}
```

```swift
import Combine
import Foundation

public enum PomodoroKind: String, Codable, Equatable {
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

    public init(id: UUID = UUID(), todoID: UUID, startedAt: Date = Date(), endedAt: Date? = nil, kind: PomodoroKind = .focus, isCompleted: Bool = false) {
        self.id = id
        self.todoID = todoID
        self.startedAt = startedAt
        self.endedAt = endedAt
        self.kind = kind
        self.isCompleted = isCompleted
    }
}
```

```swift
import Foundation

public struct ReminderPreferences: Codable, Equatable {
    public var startupConfirmationEnabled: Bool
    public var dailyReminderEnabled: Bool
    public var dailyReminderHour: Int
    public var dailyReminderMinute: Int
    public var focusMinutes: Int
    public var shortBreakMinutes: Int
    public var longBreakMinutes: Int

    public static let defaults = ReminderPreferences(
        startupConfirmationEnabled: true,
        dailyReminderEnabled: false,
        dailyReminderHour: 9,
        dailyReminderMinute: 0,
        focusMinutes: 25,
        shortBreakMinutes: 5,
        longBreakMinutes: 15
    )
}
```

- [ ] **Step 2: Add preference tests**

```swift
import XCTest
@testable import TodoCore

final class ReminderPreferencesTests: XCTestCase {
    func testDefaultPreferencesMatchFirstVersionBehavior() {
        let preferences = ReminderPreferences.defaults
        XCTAssertTrue(preferences.startupConfirmationEnabled)
        XCTAssertFalse(preferences.dailyReminderEnabled)
        XCTAssertEqual(preferences.dailyReminderHour, 9)
        XCTAssertEqual(preferences.focusMinutes, 25)
    }
}
```

- [ ] **Step 3: Verify**

Run: `swift test`

Expected: all tests pass.

## Task 3: Store And Local Persistence

**Files:**
- Create: `Sources/TodoCore/Stores/TaskStore.swift`
- Create: `Sources/TodoCore/Stores/LocalJSONStore.swift`
- Create: `Tests/TodoCoreTests/TaskStoreTests.swift`

- [ ] **Step 1: Add store tests**

```swift
import XCTest
@testable import TodoCore

final class TaskStoreTests: XCTestCase {
    func testAddCompleteAndFilterTasks() throws {
        let store = TaskStore()
        let id = store.addTask(title: "Write plan", isToday: true)
        XCTAssertEqual(store.todayTasks.map(\.id), [id])

        store.setCompleted(id: id, isCompleted: true)
        XCTAssertTrue(store.completedTasks.contains { $0.id == id })
        XCTAssertTrue(store.todayTasks.isEmpty)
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
}
```

- [ ] **Step 2: Add implementation**

```swift
import Foundation

public struct TaskSnapshot: Codable, Equatable {
    public var todos: [TodoItem]
    public var pomodoros: [PomodoroSession]
    public var preferences: ReminderPreferences

    public static let empty = TaskSnapshot(todos: [], pomodoros: [], preferences: .defaults)
}

public final class TaskStore: ObservableObject {
    @Published public private(set) var todos: [TodoItem]
    @Published public private(set) var pomodoros: [PomodoroSession]
    @Published public var preferences: ReminderPreferences

    public init(snapshot: TaskSnapshot = .empty) {
        self.todos = snapshot.todos
        self.pomodoros = snapshot.pomodoros
        self.preferences = snapshot.preferences
    }

    public var snapshot: TaskSnapshot {
        TaskSnapshot(todos: todos, pomodoros: pomodoros, preferences: preferences)
    }

    public var todayTasks: [TodoItem] {
        todos.filter { $0.isToday && !$0.isCompleted }
    }

    public var completedTasks: [TodoItem] {
        todos.filter(\.isCompleted)
    }

    @discardableResult
    public func addTask(title: String, isToday: Bool) -> UUID {
        let item = TodoItem(title: title.trimmingCharacters(in: .whitespacesAndNewlines), isToday: isToday)
        guard !item.title.isEmpty else { return item.id }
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

    public func recordPomodoro(_ session: PomodoroSession) {
        pomodoros.append(session)
    }
}
```

```swift
import Foundation

public struct LocalJSONStore {
    public var fileURL: URL

    public init(fileURL: URL) {
        self.fileURL = fileURL
    }

    public func load() throws -> TaskSnapshot {
        guard FileManager.default.fileExists(atPath: fileURL.path) else { return .empty }
        let data = try Data(contentsOf: fileURL)
        return try JSONDecoder().decode(TaskSnapshot.self, from: data)
    }

    public func save(snapshot: TaskSnapshot) throws {
        let directory = fileURL.deletingLastPathComponent()
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let data = try JSONEncoder().encode(snapshot)
        try data.write(to: fileURL, options: [.atomic])
    }
}
```

- [ ] **Step 3: Verify**

Run: `swift test`

Expected: all tests pass.

## Task 4: Pomodoro Timer Logic

**Files:**
- Create: `Sources/TodoCore/Services/PomodoroTimer.swift`
- Create: `Tests/TodoCoreTests/PomodoroTimerTests.swift`

- [ ] **Step 1: Add timer tests**

```swift
import XCTest
@testable import TodoCore

final class PomodoroTimerTests: XCTestCase {
    func testStartPauseResetAndComplete() {
        let todoID = UUID()
        let timer = PomodoroTimer()
        timer.start(todoID: todoID, kind: .focus, durationSeconds: 3)
        XCTAssertEqual(timer.state, .running)

        timer.pause()
        XCTAssertEqual(timer.state, .paused)

        timer.start(todoID: todoID, kind: .focus, durationSeconds: 3)
        timer.tick()
        timer.tick()
        let completed = timer.tick()

        XCTAssertEqual(timer.state, .idle)
        XCTAssertEqual(completed?.todoID, todoID)
        XCTAssertTrue(completed?.isCompleted == true)
    }
}
```

- [ ] **Step 2: Add timer implementation**

```swift
import Foundation

public enum PomodoroTimerState: Equatable {
    case idle
    case running
    case paused
}

public final class PomodoroTimer: ObservableObject {
    @Published public private(set) var state: PomodoroTimerState = .idle
    @Published public private(set) var remainingSeconds: Int = 0

    private var activeTodoID: UUID?
    private var activeKind: PomodoroKind = .focus
    private var startedAt: Date?

    public init() {}

    public func start(todoID: UUID, kind: PomodoroKind, durationSeconds: Int) {
        activeTodoID = todoID
        activeKind = kind
        startedAt = startedAt ?? Date()
        remainingSeconds = max(1, durationSeconds)
        state = .running
    }

    public func pause() {
        guard state == .running else { return }
        state = .paused
    }

    public func reset() {
        state = .idle
        remainingSeconds = 0
        activeTodoID = nil
        startedAt = nil
    }

    @discardableResult
    public func tick(now: Date = Date()) -> PomodoroSession? {
        guard state == .running, let todoID = activeTodoID else { return nil }
        remainingSeconds -= 1
        guard remainingSeconds <= 0 else { return nil }
        let session = PomodoroSession(todoID: todoID, startedAt: startedAt ?? now, endedAt: now, kind: activeKind, isCompleted: true)
        reset()
        return session
    }
}
```

- [ ] **Step 3: Verify**

Run: `swift test`

Expected: all tests pass.

## Task 5: Notifications

**Files:**
- Create: `Sources/TodoCore/Services/NotificationScheduler.swift`

- [ ] **Step 1: Add scheduler wrapper**

```swift
import Foundation
import UserNotifications

public final class NotificationScheduler {
    public init() {}

    public func requestAuthorization() async -> Bool {
        do {
            return try await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])
        } catch {
            return false
        }
    }

    public func scheduleDailyReminder(hour: Int, minute: Int) async {
        let content = UNMutableNotificationContent()
        content.title = "Review today's tasks"
        content.body = "Open your todo list and choose what matters today."
        content.sound = .default

        var date = DateComponents()
        date.hour = hour
        date.minute = minute

        let trigger = UNCalendarNotificationTrigger(dateMatching: date, repeats: true)
        let request = UNNotificationRequest(identifier: "daily-reminder", content: content, trigger: trigger)
        try? await UNUserNotificationCenter.current().add(request)
    }

    public func schedulePomodoroComplete() async {
        let content = UNMutableNotificationContent()
        content.title = "Pomodoro complete"
        content.body = "Nice focus session. Time for a break."
        content.sound = .default
        let request = UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: nil)
        try? await UNUserNotificationCenter.current().add(request)
    }
}
```

- [ ] **Step 2: Verify compile**

Run: `swift test`

Expected: all tests pass.

## Task 6: SwiftUI Shell

**Files:**
- Modify: `Sources/TodoApp/App/TodoApplication.swift`
- Create: `Sources/TodoApp/Views/ContentView.swift`
- Create: `Sources/TodoApp/Views/SidebarView.swift`
- Create: `Sources/TodoApp/Views/TaskListView.swift`
- Create: `Sources/TodoApp/Views/FocusPanelView.swift`
- Create: `Sources/TodoApp/Views/DailyConfirmationView.swift`

- [ ] **Step 1: Replace the starter app with store-backed content**

```swift
import SwiftUI
import TodoCore

@main
struct TodoApplication: App {
    @StateObject private var store = TaskStore()

    var body: some Scene {
        WindowGroup {
            ContentView(store: store)
                .frame(minWidth: 980, minHeight: 620)
        }
    }
}
```

- [ ] **Step 2: Add root layout**

```swift
import SwiftUI
import TodoCore

enum SidebarSelection: String, CaseIterable, Identifiable {
    case today = "Today"
    case all = "All"
    case completed = "Completed"
    var id: String { rawValue }
}

struct ContentView: View {
    @ObservedObject var store: TaskStore
    @State private var selection: SidebarSelection = .today
    @State private var selectedTodoID: UUID?
    @State private var showDailyConfirmation = true

    var body: some View {
        NavigationSplitView {
            SidebarView(selection: $selection)
        } content: {
            TaskListView(store: store, selection: selection, selectedTodoID: $selectedTodoID)
        } detail: {
            FocusPanelView(store: store, selectedTodoID: selectedTodoID)
        }
        .sheet(isPresented: $showDailyConfirmation) {
            DailyConfirmationView(store: store, isPresented: $showDailyConfirmation)
        }
    }
}
```

- [ ] **Step 3: Add child views**

```swift
import SwiftUI

struct SidebarView: View {
    @Binding var selection: SidebarSelection

    var body: some View {
        List(SidebarSelection.allCases, selection: $selection) { item in
            Text(item.rawValue)
        }
        .listStyle(.sidebar)
    }
}
```

```swift
import SwiftUI
import TodoCore

struct TaskListView: View {
    @ObservedObject var store: TaskStore
    var selection: SidebarSelection
    @Binding var selectedTodoID: UUID?
    @State private var draftTitle = ""

    private var tasks: [TodoItem] {
        switch selection {
        case .today: return store.todayTasks
        case .all: return store.todos
        case .completed: return store.completedTasks
        }
    }

    var body: some View {
        VStack {
            HStack {
                TextField("Add a task", text: $draftTitle)
                    .textFieldStyle(.roundedBorder)
                    .onSubmit(addTask)
                Button("Add", action: addTask)
            }
            .padding()

            List(tasks, selection: $selectedTodoID) { task in
                HStack {
                    Button(task.isCompleted ? "✓" : "○") {
                        store.setCompleted(id: task.id, isCompleted: !task.isCompleted)
                    }
                    .buttonStyle(.plain)
                    Text(task.title)
                    Spacer()
                    Button("Delete") {
                        store.deleteTask(id: task.id)
                    }
                }
            }
        }
    }

    private func addTask() {
        let id = store.addTask(title: draftTitle, isToday: selection != .completed)
        selectedTodoID = id
        draftTitle = ""
    }
}
```

```swift
import SwiftUI
import TodoCore

struct FocusPanelView: View {
    @ObservedObject var store: TaskStore
    var selectedTodoID: UUID?
    @StateObject private var timer = PomodoroTimer()

    private var selectedTask: TodoItem? {
        store.todos.first { $0.id == selectedTodoID }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(selectedTask?.title ?? "Select a task")
                .font(.title2)
            Text("Remaining: \(timer.remainingSeconds)s")
            HStack {
                Button("Start") {
                    guard let id = selectedTodoID else { return }
                    timer.start(todoID: id, kind: .focus, durationSeconds: store.preferences.focusMinutes * 60)
                }
                Button("Pause") { timer.pause() }
                Button("Reset") { timer.reset() }
            }
            Text("Today's Pomodoros: \(store.pomodoros.filter { $0.isCompleted }.count)")
            Toggle("Daily reminder", isOn: $store.preferences.dailyReminderEnabled)
        }
        .padding()
    }
}
```

```swift
import SwiftUI
import TodoCore

struct DailyConfirmationView: View {
    @ObservedObject var store: TaskStore
    @Binding var isPresented: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Today")
                .font(.title)
            ForEach(store.todayTasks) { task in
                Text(task.title)
            }
            Button("Continue") {
                isPresented = false
            }
            .keyboardShortcut(.defaultAction)
        }
        .padding()
        .frame(width: 420)
    }
}
```

- [ ] **Step 4: Verify**

Run: `swift test`

Expected: all tests pass and app target compiles.

## Task 7: Build Helper And Manual Run

**Files:**
- Create: `script/build_and_run.sh`
- Create: `.codex/environments/environment.toml`

- [ ] **Step 1: Add run helper**

```bash
#!/usr/bin/env bash
set -euo pipefail
swift run TodoDesktop
```

- [ ] **Step 2: Add Codex environment**

```toml
[commands]
run = "script/build_and_run.sh"
test = "swift test"
```

- [ ] **Step 3: Make script executable and verify**

Run: `chmod +x script/build_and_run.sh && swift test`

Expected: all tests pass.

## Final Verification

- [ ] Run `swift test`.
- [ ] Run `swift run TodoDesktop`.
- [ ] Add a task.
- [ ] Complete and uncomplete a task.
- [ ] Delete a task.
- [ ] Start a Pomodoro session with a shortened test duration during manual testing.
- [ ] Confirm the daily confirmation sheet appears when enabled.
- [ ] Confirm reminder toggle state is visible in the focus panel.

## Notes

This plan intentionally keeps the first UI plain and native. After the app compiles and core flows work, visual polish can be handled as a separate pass without disturbing the model, persistence, and timer boundaries.
