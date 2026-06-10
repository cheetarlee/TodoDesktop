# Calendar Planning Redesign

Date: 2026-06-09

## Goal

Redesign the macOS todo app around a calendar planning workflow. The app should keep all tasks visible, let users drag tasks onto an internal calendar, provide clear usage guidance, and adopt a warmer cute-healing visual style.

This redesign replaces the current three-column todo plus Pomodoro focus layout with a planning desk: task pool, calendar, and task details.

## Product Direction

The main window becomes a three-area planning desk:

- Left: all-task pool.
- Center: internal calendar planning area with week and month modes.
- Right: selected task details with notes.

Pomodoro controls are removed from the right-side main workflow. The right side focuses only on task information, scheduled date, completion state, and notes.

## First-Version Scope

Included:

- Show all tasks in the left task pool.
- Visually distinguish unscheduled, scheduled, and completed tasks.
- Add notes to each task.
- Add a scheduled date to each task.
- Default to a week calendar view.
- Allow switching to a month calendar view.
- Drag a task from the task pool onto a calendar day to schedule it.
- Drag a scheduled task to another calendar day to reschedule it.
- Allow unscheduling a task by clearing its scheduled date from the detail panel.
- Select a task from either the task pool or calendar.
- Edit task title and notes in the detail panel.
- Keep completion controls visible and understandable.
- Add first-launch guidance for the redesigned workflow.
- Add small contextual help affordances for unclear controls.
- Refresh the visual style with cute-healing colors, icons, rounded task rows, and light motion.

Deferred:

- Apple Calendar event creation.
- Full two-way Apple Calendar sync.
- Dragging tasks directly into the external Apple Calendar app.
- Complex recurring tasks.
- Multi-project planning.
- Game-like rewards, levels, or badges.

## Data Model Changes

`TodoItem` gains:

- `scheduledDate: Date?` for the internal calendar day assignment.
- `notes: String` for detail-panel notes.

The existing `isToday` flag should be retired or treated as a compatibility value during migration. Calendar planning should derive "today" from `scheduledDate`, not from a separate boolean.

Existing JSON data should remain loadable. When older tasks do not contain `scheduledDate` or `notes`, decoding should default them to `nil` and an empty string.

## Main Layout

### Task Pool

The left task pool shows every task. It should remain visible while the user plans the week or month.

Task rows should include:

- A leading status icon.
- Task title.
- A small scheduled-date chip when a date exists.
- A completed visual state when done.
- A drag affordance or tooltip explaining that tasks can be dragged onto the calendar.

Filtering can be lightweight: All, Unscheduled, Scheduled, Completed. These can be segmented controls or sidebar chips, but the user must always have a way to return to the full list.

### Calendar Planning Area

The center area has a week/month segmented control.

Week view:

- Shows seven day columns.
- Defaults to the current week or today-forward week.
- Each day column accepts dropped tasks.
- Scheduled tasks appear inside their assigned day.

Month view:

- Shows a normal month grid.
- Each day cell accepts dropped tasks.
- If a day has many tasks, show a compact count or the first few tasks, keeping layout stable.

Dropping a task on a day sets `scheduledDate` to that day. Dropping a scheduled task onto a different day updates the date.

### Detail Panel

The right panel is task-specific and no longer contains Pomodoro controls.

When a task is selected, it shows:

- Editable title.
- Completion toggle.
- Scheduled date display.
- Clear date button.
- Notes text editor.

When no task is selected, it shows a soft empty state explaining that selecting a task opens details.

## Guidance

Use a first-launch guide for the redesigned interface. It should be short and dismissible:

1. Left side contains all tasks.
2. Drag tasks onto the calendar to plan them.
3. Use the right panel for notes and details.

After the first guide is dismissed, store a local preference so it does not appear again.

Contextual help should be small:

- A help button near the week/month control.
- Tooltips on drag handles, date chips, and clear-date control.
- Plain wording, not technical explanations.

## Visual Style

The visual direction is cute-healing:

- Soft, warm accent colors.
- Rounded task rows and calendar items.
- SF Symbols for task, calendar, note, complete, and drag affordances.
- Gentle hover and drag-highlight states.
- Subtle animation when a task is scheduled or completed.

The app should remain readable and efficient. The style should feel friendly, not childish or game-like.

## Error Handling

Local persistence errors continue to show non-modal error messages.

If drag-and-drop receives an unknown task ID or invalid date, the app should ignore the drop and keep the current state unchanged.

If old data lacks new fields, migration defaults should keep tasks visible and editable.

## Verification Plan

Verify:

- Existing tasks still load.
- New tasks default to no scheduled date and empty notes.
- Notes can be edited and persist after restart.
- A task can be dragged from the task pool to a week-view day.
- A task can be dragged from the task pool to a month-view day.
- A scheduled task can be rescheduled.
- A scheduled date can be cleared from the detail panel.
- Completed tasks remain visible in the all-task pool.
- First-launch guide appears once and can be dismissed.
- Contextual help is visible for unclear controls.
- `swift test` passes.
- The macOS app builds and launches.

## Future Apple Calendar Path

The first implementation should not create Apple Calendar events. It should prepare for that path by keeping `scheduledDate` as a clear model field and by avoiding UI assumptions that only internal calendar planning exists.

A future integration can add an "Add to Apple Calendar" action in the detail panel or menu after the internal scheduling workflow is stable.
