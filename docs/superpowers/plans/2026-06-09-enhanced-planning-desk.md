# Enhanced Planning Desk Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Upgrade the current planning desk into a richer scheduling app with task management actions, range-based Gantt scheduling, hourly planning, completion animations, and a preset-plus-custom theme system.

**Architecture:** Keep the existing SwiftPM app and continue using `TaskStore` as the single source of truth. Migrate the task model from single-date planning to date ranges plus style metadata, then layer in focused SwiftUI views for task menus, Gantt bars, hourly planning, celebratory completion feedback, and persisted theme settings.

**Tech Stack:** Swift 5.8, SwiftUI, XCTest, local JSON persistence, macOS drag-and-drop with `NSItemProvider`, context menus, and `@AppStorage`.

---

## File Map

- Modify `Sources/TodoCore/Models/TodoItem.swift`: replace `scheduledDate` with `startDate`, `endDate`, add style token, keep backward-compatible decoding.
- Modify `Sources/TodoCore/Stores/TaskStore.swift`: migrate range logic, duplicate task API, hourly/range scheduling helpers, and completion animation trigger state.
- Modify `Tests/TodoCoreTests/TaskStoreTests.swift`: add migration, duplication, range, and clearing tests.
- Modify `Sources/TodoApp/Views/ContentView.swift`: add stage mode switching and theme application.
- Modify `Sources/TodoApp/Views/TaskListView.swift`: add right-click management, richer task rows, and planned-state metadata.
- Modify `Sources/TodoApp/Views/PlanningCalendarView.swift`: replace single-day scheduling with week Gantt, month overview, and day hourly planning.
- Modify `Sources/TodoApp/Views/TaskDetailView.swift`: show start/end range and style information.
- Modify `Sources/TodoApp/Views/GuideOverlayView.swift`: refresh copy for task management and range planning.
- Modify `Sources/TodoApp/Views/Theme.swift`: add preset theme data, custom settings, doodle treatment, and app-wide styling.
- Create `Sources/TodoCore/Models/ThemePreferences.swift`: theme persistence model.
- Create `Tests/TodoCoreTests/ThemePreferencesTests.swift`: theme defaults and persistence tests.

## Task 1: Range-Based Task Model

**Files:**
- Modify: `Sources/TodoCore/Models/TodoItem.swift`
- Modify: `Tests/TodoCoreTests/TaskStoreTests.swift`

- [ ] **Step 1: Add failing migration tests**

Add tests proving that:

```swift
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
}
```

- [ ] **Step 2: Implement range fields and compatibility decoding**

In `TodoItem`, replace single-date scheduling with:

```swift
public var startDate: Date?
public var endDate: Date?
public var styleToken: String
```

Update `CodingKeys` and `init(from:)` so:

```swift
let legacyScheduledDate = try container.decodeIfPresent(Date.self, forKey: .scheduledDate)
startDate = try container.decodeIfPresent(Date.self, forKey: .startDate) ?? legacyScheduledDate
endDate = try container.decodeIfPresent(Date.self, forKey: .endDate) ?? legacyScheduledDate
styleToken = try container.decodeIfPresent(String.self, forKey: .styleToken) ?? "default"
```

- [ ] **Step 3: Run tests**

Run:

```bash
HOME="$PWD/.swiftpm-home" CLANG_MODULE_CACHE_PATH="$PWD/.build/module-cache" swift test --disable-sandbox --cache-path "$PWD/.build/cache"
```

Expected: tests pass and migration test succeeds.

## Task 2: Store Range Scheduling And Duplication

**Files:**
- Modify: `Sources/TodoCore/Stores/TaskStore.swift`
- Modify: `Tests/TodoCoreTests/TaskStoreTests.swift`

- [ ] **Step 1: Add failing store tests**

Add tests proving:

```swift
func testDuplicateTaskCopiesNotesAndStyleButNotCompletionOrSchedule() throws {
    let store = TaskStore()
    let id = try XCTUnwrap(store.addTask(title: "Source", isToday: false))
    store.updateNotes(id: id, notes: "Reusable")
    store.updateStyleToken(id: id, styleToken: "sunset")
    store.setCompleted(id: id, isCompleted: true)
    store.updateDateRange(id: id, start: Date(timeIntervalSince1970: 100), end: Date(timeIntervalSince1970: 200))

    let copyID = try XCTUnwrap(store.duplicateTask(id: id))
    let copy = try XCTUnwrap(store.todos.first { $0.id == copyID })

    XCTAssertEqual(copy.title, "Source copy")
    XCTAssertEqual(copy.notes, "Reusable")
    XCTAssertEqual(copy.styleToken, "sunset")
    XCTAssertFalse(copy.isCompleted)
    XCTAssertNil(copy.startDate)
    XCTAssertNil(copy.endDate)
}

func testUpdateDateRangeNormalizesStartAndEnd() throws {
    let store = TaskStore()
    let id = try XCTUnwrap(store.addTask(title: "Range", isToday: false))
    let later = Date(timeIntervalSince1970: 500)
    let earlier = Date(timeIntervalSince1970: 100)

    store.updateDateRange(id: id, start: later, end: earlier)

    let task = try XCTUnwrap(store.todos.first { $0.id == id })
    XCTAssertEqual(task.startDate, earlier)
    XCTAssertEqual(task.endDate, later)
}
```

- [ ] **Step 2: Implement store APIs**

Add:

```swift
public func updateDateRange(id: UUID, start: Date?, end: Date?)
public func clearDateRange(id: UUID)
public func duplicateTask(id: UUID) -> UUID?
public func updateStyleToken(id: UUID, styleToken: String)
```

Update filters to use `startDate` and `endDate`, not `scheduledDate`.

- [ ] **Step 3: Run tests**

Run the `swift test` command above.

Expected: tests pass with new range and duplication coverage.

## Task 3: Theme Preferences Model

**Files:**
- Create: `Sources/TodoCore/Models/ThemePreferences.swift`
- Create: `Tests/TodoCoreTests/ThemePreferencesTests.swift`

- [ ] **Step 1: Add failing tests**

Create tests for defaults and codable round-trip:

```swift
func testThemePreferencesDefaults() {
    let theme = ThemePreferences.defaults
    XCTAssertEqual(theme.presetID, "cream-journal")
    XCTAssertEqual(theme.doodleDensity, 0.5)
}
```

- [ ] **Step 2: Implement theme model**

Add a codable model like:

```swift
public struct ThemePreferences: Codable, Equatable {
    public var presetID: String
    public var accentHex: String
    public var textureStrength: Double
    public var doodleDensity: Double
    public var headingStyle: String
    public static let defaults = ThemePreferences(
        presetID: "cream-journal",
        accentHex: "#F36F6F",
        textureStrength: 0.4,
        doodleDensity: 0.5,
        headingStyle: "playful-rounded"
    )
}
```

- [ ] **Step 3: Run tests**

Run the `swift test` command above.

Expected: tests pass.

## Task 4: Task Pool Management

**Files:**
- Modify: `Sources/TodoApp/Views/TaskListView.swift`

- [ ] **Step 1: Add context menu actions**

Attach a context menu to task rows:

```swift
.contextMenu {
    Button("Edit title") { selectedTodoID = task.id }
    Button("Duplicate") { _ = store.duplicateTask(id: task.id) }
    Button(task.isCompleted ? "Mark incomplete" : "Mark complete") {
        store.setCompleted(id: task.id, isCompleted: !task.isCompleted)
    }
    Button("Clear schedule") { store.clearDateRange(id: task.id) }
    Divider()
    Button("Delete", role: .destructive) { store.deleteTask(id: task.id) }
}
```

- [ ] **Step 2: Show richer row state**

Update row chips to show:

```swift
if let start = task.startDate, let end = task.endDate {
    Text("\(start.formatted(date: .abbreviated, time: .omitted)) - \(end.formatted(date: .abbreviated, time: .omitted))")
}
```

- [ ] **Step 3: Run tests**

Run the `swift test` command above.

Expected: tests pass and app target compiles.

## Task 5: Week Gantt Range Bars

**Files:**
- Modify: `Sources/TodoApp/Views/PlanningCalendarView.swift`

- [ ] **Step 1: Add date span math helpers**

Create helpers that map a task range onto week columns:

```swift
private func dayOffset(for date: Date, from start: Date) -> Int {
    calendar.dateComponents([.day], from: calendar.startOfDay(for: start), to: calendar.startOfDay(for: date)).day ?? 0
}
```

- [ ] **Step 2: Render Gantt bars**

Replace single-day chips with range bars that span columns using `GeometryReader`, `offset`, and width based on start/end offsets.

- [ ] **Step 3: Add drag and edge resize gestures**

Use `DragGesture()` for whole-bar movement and lightweight left/right edge handles to update the range with `store.updateDateRange`.

- [ ] **Step 4: Run tests**

Run the `swift test` command above.

Expected: tests pass and week view compiles with range bars.

## Task 6: Month And Hourly Planning

**Files:**
- Modify: `Sources/TodoApp/Views/PlanningCalendarView.swift`

- [ ] **Step 1: Add month range display**

Show compact span-aware task strips in month cells, falling back to a `+N more` summary when crowded.

- [ ] **Step 2: Add day hourly mode**

Extend `CalendarMode` with:

```swift
case day = "Day"
```

Render an hourly lane view for one chosen day with draggable task blocks.

- [ ] **Step 3: Reuse date-range updates**

When an hourly drag changes time placement, update the task with `store.updateDateRange` using full `Date` values that keep the selected day but adjust the hour.

- [ ] **Step 4: Run tests**

Run the `swift test` command above.

Expected: tests pass and all three planning modes compile.

## Task 7: Detail Panel For Range And Style

**Files:**
- Modify: `Sources/TodoApp/Views/TaskDetailView.swift`

- [ ] **Step 1: Replace single-date detail UI**

Show:

```swift
DatePicker("Start", selection: Binding(...), displayedComponents: [.date, .hourAndMinute])
DatePicker("End", selection: Binding(...), displayedComponents: [.date, .hourAndMinute])
```

plus a style token picker and notes editor.

- [ ] **Step 2: Wire persistence**

Update title, notes, range, completion, and style through store APIs, saving to `localStore` after each change.

- [ ] **Step 3: Run tests**

Run the `swift test` command above.

Expected: tests pass and app target compiles.

## Task 8: Completion Animation

**Files:**
- Modify: `Sources/TodoApp/Views/TaskListView.swift`
- Modify: `Sources/TodoApp/Views/PlanningCalendarView.swift`

- [ ] **Step 1: Add local animation state**

Track recently completed task IDs in view state:

```swift
@State private var celebratingTaskIDs: Set<UUID> = []
```

- [ ] **Step 2: Animate completion**

When a task completes, insert its ID, apply scale and symbol burst overlays, then remove it after a short delay using `DispatchQueue.main.asyncAfter`.

- [ ] **Step 3: Run tests**

Run the `swift test` command above.

Expected: tests pass and app target compiles.

## Task 9: Preset Plus Custom Theme System

**Files:**
- Modify: `Sources/TodoApp/Views/Theme.swift`
- Modify: `Sources/TodoApp/Views/ContentView.swift`
- Modify: `Sources/TodoApp/Views/GuideOverlayView.swift`

- [ ] **Step 1: Add preset theme definitions**

Define 4 presets:

```swift
cream-journal
forest-notes
sunset-planner
classroom-doodle
```

Each preset should provide accent colors, background colors, and doodle treatment values.

- [ ] **Step 2: Add custom controls**

Use `@AppStorage` for:

```swift
selectedThemePreset
customAccentHex
textureStrength
doodleDensity
headingStyle
```

Render a small theme popover or panel with preset buttons and custom sliders/pickers.

- [ ] **Step 3: Apply theme globally**

Drive panel fills, background tone, headings, and doodle overlays from the selected theme preferences.

- [ ] **Step 4: Run tests**

Run the `swift test` command above.

Expected: tests pass and app target compiles.

## Final Verification

- [ ] Run:

```bash
HOME="$PWD/.swiftpm-home" CLANG_MODULE_CACHE_PATH="$PWD/.build/module-cache" swift test --disable-sandbox --cache-path "$PWD/.build/cache"
```

Expected: all XCTest cases pass.

- [ ] Run:

```bash
./script/build_and_run.sh
```

Expected: app builds, packages, and attempts to open `dist/TodoDesktop.app` from a normal user terminal.

- [ ] Manual checks:

All tasks visible in left pool.
Right-click menu shows edit, duplicate, delete, complete, clear schedule.
Duplicated tasks keep notes/style but not completion or schedule.
Week Gantt bars move and resize.
Month view stays readable with multiple planned tasks.
Day hourly mode shows detailed placement.
Right panel edits notes and range.
Completing a task plays a short celebratory animation.
Preset themes switch the full interface.
Custom theme controls persist after relaunch.
