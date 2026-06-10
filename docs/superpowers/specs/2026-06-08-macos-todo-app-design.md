# macOS Todo App Design

Date: 2026-06-08

## Goal

Build a native macOS desktop app for personal todo tracking. The first version should feel minimal and fast for daily use, while adding two lightweight execution aids: Pomodoro focus sessions and a daily reminder flow.

The app should avoid complex project management in version one. It should support a reliable local-first workflow and keep the data model ready for a future iCloud sync layer.

## Product Direction

The app will use a three-column macOS layout:

- Sidebar: lightweight navigation for Today, All, and Completed.
- Task list: the main working area for adding, completing, deleting, and selecting todos.
- Focus panel: details for the selected task, Pomodoro controls, today Pomodoro count, and reminder settings.

This direction keeps the core todo experience simple while giving Pomodoro and reminders a natural place in the interface.

## First-Version Scope

Included:

- Add a todo quickly from the main list.
- Mark a todo complete or incomplete.
- Delete todos.
- View Today, All, and Completed lists.
- Choose whether a todo belongs to Today.
- Select a todo and start a Pomodoro session for it.
- Support focus, short break, and long break Pomodoro cycles.
- Allow Pomodoro durations to be adjusted.
- Record completed Pomodoro sessions.
- Show today's completed Pomodoro count.
- Show a startup daily confirmation flow when enabled.
- Allow a fixed daily reminder time.
- Use macOS local notifications for daily reminders and Pomodoro completion.
- Persist all app data locally.

Excluded from the first version:

- User accounts.
- iCloud sync.
- Multi-device sync.
- Collaboration.
- Tags, projects, or complex task hierarchy.
- Calendar integration.
- Advanced productivity analytics beyond today's Pomodoro count.

## User Experience

On launch, if startup confirmation is enabled, the app shows a Today confirmation surface. The user can review today's tasks and continue into the main window. This flow should be lightweight and dismissible, not a blocking setup wizard.

The main window presents the sidebar, task list, and focus panel. The toolbar includes the main add action. The task list also supports quick entry near the top so adding a task does not require leaving the keyboard.

When a task is selected, the focus panel lets the user start, pause, reset, and complete Pomodoro sessions. The panel also shows today's completed Pomodoro count and reminder controls.

The reminder settings should show whether notifications are enabled. If notification permission is missing, the app should make the status clear and provide a path to request permission or open the relevant system settings.

## Architecture

The app will be built with SwiftUI using native macOS scene and window patterns.

Planned source structure:

- `App/`: app entry point, scene setup, and macOS app delegate glue if needed.
- `Views/`: root layout, sidebar, task list, focus panel, reminder controls, and daily confirmation view.
- `Models/`: todo item, Pomodoro session, reminder preferences, and selection types.
- `Stores/`: local persistence and app state ownership.
- `Services/`: timer engine and notification scheduling.
- `Support/`: small date, formatting, and file-location helpers.

State ownership:

- App-wide data lives in a root `TaskStore`.
- Window selection and transient UI state stay scene-scoped.
- Timer state lives in a focused timer service that can be tested independently.
- User preferences, including reminder settings and Pomodoro durations, are persisted through the local store or app storage depending on implementation fit.

## Data Model

Todo item:

- Stable ID.
- Title.
- Completion state.
- Today flag.
- Created date.
- Optional completed date.

Pomodoro session:

- Stable ID.
- Todo ID.
- Start date.
- End date.
- Session kind: focus, short break, or long break.
- Completion state.

Reminder preferences:

- Startup confirmation enabled.
- Daily reminder enabled.
- Daily reminder time.
- Notification authorization status as observed by the app.
- Pomodoro duration settings.

The first version stores data in a local JSON file controlled by the store layer. This keeps the implementation understandable and testable while allowing a future CloudKit-backed store to replace the persistence implementation without redesigning the views.

## Notifications And Reminders

The app uses macOS local notifications for:

- Daily reminder at the configured time.
- Pomodoro completion.
- Break completion if the timer cycle is active.

When the user enables reminders for the first time, the app requests notification permission. If permission is denied or unavailable, reminder settings remain visible but show that notifications need attention.

Daily startup confirmation is an in-app flow and does not depend on notification permission.

## Error Handling

Local persistence errors should not crash the app. If loading fails, the app should show a recoverable empty state and preserve the failed file when possible. If saving fails, the UI should show a clear non-modal error state so the user understands changes may not have been saved.

Notification permission failures should be shown in the reminder settings area. Timer behavior should continue locally even when notifications are unavailable.

## Verification Plan

The first implementation should be verified by:

- Building and launching the macOS app.
- Adding a todo.
- Completing and uncompleting a todo.
- Deleting a todo.
- Confirming data persists after app relaunch.
- Showing Today, All, and Completed lists.
- Running a Pomodoro session and recording completion.
- Showing today's Pomodoro count.
- Saving reminder preferences.
- Handling missing notification permission gracefully.
- Showing the startup Today confirmation flow when enabled.

## Open Implementation Notes

Use native macOS affordances where they fit: sidebar selection, toolbar actions, keyboard shortcuts for common actions, and system-adaptive colors. Keep the visual design quiet, utility-focused, and suitable for repeated daily use.
