# Calendar Planning Redesign Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Replace the current todo/Pomodoro-centered UI with a cute-healing calendar planning desk: all tasks on the left, week/month calendar in the center, and editable task details with notes on the right.

**Architecture:** Keep the existing SwiftPM package and `TodoCore` store. Add `scheduledDate` and `notes` to `TodoItem` with backward-compatible decoding, expand `TaskStore` scheduling APIs, then replace the SwiftUI layout with focused planning views.

**Tech Stack:** Swift 5.8, SwiftUI, XCTest, local JSON persistence, macOS drag-and-drop using `NSItemProvider`.

---

## File Map

- Modify `Sources/TodoCore/Models/TodoItem.swift`: add `scheduledDate`, `notes`, and compatibility decoding.
- Modify `Sources/TodoCore/Stores/TaskStore.swift`: add filtering, scheduling, title, and notes update APIs.
- Modify `Tests/TodoCoreTests/TaskStoreTests.swift`: add migration, scheduling, notes tests.
- Modify `Sources/TodoApp/Views/ContentView.swift`: replace sidebar/detail layout with planning desk.
- Replace `Sources/TodoApp/Views/TaskListView.swift`: all-task pool with filters and drag source.
- Create `Sources/TodoApp/Views/PlanningCalendarView.swift`: week/month calendar and drop targets.
- Create `Sources/TodoApp/Views/TaskDetailView.swift`: title, completion, scheduled date, notes.
- Create `Sources/TodoApp/Views/GuideOverlayView.swift`: first-launch guide and contextual help.
- Create `Sources/TodoApp/Views/Theme.swift`: cute-healing colors and reusable styling.
- Keep `Sources/TodoApp/Views/FocusPanelView.swift`: no longer used by `ContentView`.

## Task 1: Data Model And Store

**Files:**
- Modify: `Sources/TodoCore/Models/TodoItem.swift`
- Modify: `Sources/TodoCore/Stores/TaskStore.swift`
- Modify: `Tests/TodoCoreTests/TaskStoreTests.swift`

- [ ] **Step 1: Add failing tests**

Add tests proving:

```swift
func testTaskSchedulingAndNotes() throws {
    let store = TaskStore()
    let id = try XCTUnwrap(store.addTask(title: "Plan calendar", isToday: false))
    let date = Date(timeIntervalSince1970: 1_800_000_000)

    store.scheduleTask(id: id, on: date)
    store.updateNotes(id: id, notes: "Drag this into a day.")
    store.updateTitle(id: id, title: "Plan calendar view")

    let task = try XCTUnwrap(store.todos.first { $0.id == id })
    XCTAssertEqual(task.scheduledDate, date)
    XCTAssertEqual(task.notes, "Drag this into a day.")
    XCTAssertEqual(task.title, "Plan calendar view")

    store.clearScheduledDate(id: id)
    XCTAssertNil(store.todos.first { $0.id == id }?.scheduledDate)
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
```

- [ ] **Step 2: Implement model/store APIs**

Add `scheduledDate`, `notes`, custom `Codable` defaults, and store methods:

```swift
public func scheduleTask(id: UUID, on date: Date)
public func clearScheduledDate(id: UUID)
public func updateTitle(id: UUID, title: String)
public func updateNotes(id: UUID, notes: String)
public var unscheduledTasks: [TodoItem]
public var scheduledTasks: [TodoItem]
```

- [ ] **Step 3: Verify**

Run:

```bash
HOME="$PWD/.swiftpm-home" CLANG_MODULE_CACHE_PATH="$PWD/.build/module-cache" swift test --disable-sandbox --cache-path "$PWD/.build/cache"
```

Expected: all tests pass.

## Task 2: Planning Desk Shell

**Files:**
- Modify: `Sources/TodoApp/Views/ContentView.swift`
- Create: `Sources/TodoApp/Views/Theme.swift`

- [ ] **Step 1: Replace root layout**

Use an `HStack` planning desk:

```swift
TaskListView(...)
PlanningCalendarView(...)
TaskDetailView(...)
```

Keep `selectedTodoID`, add `calendarMode`, and show the guide sheet based on `@AppStorage("hasSeenPlanningGuide")`.

- [ ] **Step 2: Add theme helpers**

Create a `PlanningTheme` enum with soft backgrounds, accent colors, rounded card modifiers, and gentle animation defaults.

- [ ] **Step 3: Verify build**

Run the same `swift test` command.

Expected: app target compiles.

## Task 3: All-Task Pool

**Files:**
- Replace: `Sources/TodoApp/Views/TaskListView.swift`

- [ ] **Step 1: Build visible all-task list**

Show filters `All`, `Unscheduled`, `Scheduled`, `Completed`. Each row shows status icon, title, date chip if scheduled, drag icon, and tooltip.

- [ ] **Step 2: Add drag source**

Attach:

```swift
.onDrag { NSItemProvider(object: task.id.uuidString as NSString) }
```

- [ ] **Step 3: Verify build**

Run `swift test` command.

Expected: app target compiles.

## Task 4: Week And Month Calendar

**Files:**
- Create: `Sources/TodoApp/Views/PlanningCalendarView.swift`

- [ ] **Step 1: Add calendar mode UI**

Add segmented week/month picker and help button.

- [ ] **Step 2: Add week view**

Render seven day columns, show tasks whose `scheduledDate` matches each day, and accept dropped task IDs.

- [ ] **Step 3: Add month view**

Render month grid, show compact task chips/counts, and accept dropped task IDs.

- [ ] **Step 4: Verify build**

Run `swift test` command.

Expected: app target compiles.

## Task 5: Detail Panel And Notes

**Files:**
- Create: `Sources/TodoApp/Views/TaskDetailView.swift`

- [ ] **Step 1: Add selected task details**

Show editable title, completion toggle, scheduled date, clear date button, and notes editor.

- [ ] **Step 2: Persist edits**

Use `TaskStore.updateTitle`, `updateNotes`, `setCompleted`, and `clearScheduledDate`.

- [ ] **Step 3: Verify build**

Run `swift test` command.

Expected: app target compiles.

## Task 6: Guide And Visual Polish

**Files:**
- Create: `Sources/TodoApp/Views/GuideOverlayView.swift`
- Modify: `Sources/TodoApp/Views/ContentView.swift`
- Modify: `Sources/TodoApp/Views/TaskListView.swift`
- Modify: `Sources/TodoApp/Views/PlanningCalendarView.swift`
- Modify: `Sources/TodoApp/Views/TaskDetailView.swift`

- [ ] **Step 1: Add first-launch guide**

Show three short points: task pool, drag to calendar, notes on right.

- [ ] **Step 2: Add contextual help**

Use `help(...)` and small `questionmark.circle` buttons near unclear controls.

- [ ] **Step 3: Add gentle motion**

Use `.animation(.spring(response: 0.25, dampingFraction: 0.85), value: ...)` for list/calendar changes.

- [ ] **Step 4: Verify**

Run `swift test` and `./script/build_and_run.sh`.

Expected: tests pass; app builds and opens through the script in a normal user terminal.

## Final Verification

- [ ] `swift test` passes.
- [ ] App builds.
- [ ] All tasks appear in the left task pool.
- [ ] Task can be dragged to week day.
- [ ] Task can be dragged to month day.
- [ ] Scheduled date appears in task row and detail panel.
- [ ] Clear date removes scheduling.
- [ ] Notes edit and persist.
- [ ] First-launch guide appears and can be dismissed.
- [ ] Right panel no longer shows Pomodoro controls.
