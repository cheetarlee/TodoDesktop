# Enhanced Planning Desk

Date: 2026-06-09

## Goal

Evolve the calendar planning redesign into a richer planning tool with task management actions, Gantt-style scheduling, hourly planning, completion animations, and a more playful doodle-driven theme system.

The result should feel like a warm, expressive planning desk rather than a plain utility list.

## Product Direction

The main window remains a three-area planning desk:

- Left: all-task pool with right-click management.
- Center: planning stage with week Gantt, month overview, and day hourly timeline.
- Right: task details with notes and timing information.

The experience should feel more alive and stylized, but still remain usable for real planning work.

## First-Version Scope

Included:

- All tasks remain visible in the left task pool.
- Right-click task management menu for edit, copy, delete, complete, and clear schedule.
- Tasks gain start date and end date.
- Tasks can be arranged as date ranges in week and month planning views.
- Tasks can be refined into hourly placement in a day timeline view.
- Tasks can be moved by dragging the task bar.
- Task duration can be changed by dragging the left or right edge of the task bar.
- Task details include notes and timing data.
- Completed tasks play a short fun animation.
- Theme settings support both presets and custom style adjustments.
- The UI adopts a doodle or planner-journal look.

Deferred:

- Multi-user collaboration.
- Apple Calendar sync implementation.
- Recurring rules beyond simple copy or duplicate flows.
- Arbitrary asset uploads for custom backgrounds.

## Data Model Changes

`TodoItem` should evolve from single-day scheduling to range-based scheduling:

- `startDate: Date?`
- `endDate: Date?`
- optional time granularity for hourly view, either by reusing full `Date` values or by storing time-aware values directly in the date range
- `notes: String`
- lightweight appearance metadata such as a color or theme token

Existing tasks must remain loadable. Older JSON data without the new fields should decode safely with empty defaults.

The previous `scheduledDate` can be migrated into:

- `startDate = scheduledDate`
- `endDate = scheduledDate`

so no existing task disappears after migration.

## Left Task Pool

The left panel is the permanent task pool. It should support:

- filter states such as all, unscheduled, planned, completed
- clear visual status for each task
- right-click context menu

Right-click menu actions:

- Edit title
- Duplicate task
- Delete task
- Mark complete or incomplete
- Clear schedule

Task duplication defaults:

- copy title
- copy notes
- copy style or color
- do not copy completion state
- do not copy scheduled range in the first version

This keeps duplication useful without accidentally cloning old deadlines.

## Center Planning Stage

The center planning stage has three modes:

### Week Gantt

This is the primary planning view.

- Days are columns.
- Tasks appear as horizontal bars spanning their start and end date.
- Dragging a bar moves the whole range.
- Dragging left edge changes start date.
- Dragging right edge changes end date.
- Unscheduled tasks can be dropped into the chart to create a first date range.

### Month Overview

This is a compressed longer-horizon view.

- Tasks appear as span-aware chips or bars across month cells.
- When space is limited, the UI compresses gracefully instead of overcrowding.
- The user can still drag tasks onto a day to create a first range.

### Day Hourly Timeline

This is the detailed planning view.

- The user can place a task into concrete hours within a day.
- Tasks can be stretched vertically or horizontally depending on the chosen layout.
- This is a refinement of the day, not a separate unrelated scheduling model.

The first version should ensure that daily hourly placement stays consistent with the task's broader start and end dates.

## Right Detail Panel

The right panel shows:

- editable title
- notes editor
- completion state
- start date
- end date
- quick clear or reset actions
- appearance or theme token preview when useful

It should remain focused on editing one task at a time and not become a second planning canvas.

## Completion Animation

Completing a task should trigger a gentle, cheerful effect:

- brief scale or bounce
- a short color shimmer or flash
- a small sticker-like icon burst such as stars, hearts, or check bubbles

The animation must be brief and not block interaction. It should feel rewarding, not loud.

## Visual Direction

The visual style is more expressive than before:

- rounded cards and bars
- notebook or planner energy
- soft doodle accents
- warmer, more varied colors
- theme-based typography choices
- stronger iconography

This should feel like a designed product, not a flat system-default dashboard.

## Theme System

Theme settings should support two layers:

### Preset Themes

Examples:

- Cream Journal
- Forest Notes
- Sunset Planner
- Classroom Doodle

### Custom Adjustments

The user can customize:

- primary accent color
- background pattern or texture strength
- doodle illustration density
- title or heading style

The first version should store theme settings locally and apply them across the whole app.

## Guidance

The first-launch guide should be updated to reflect the richer workflow:

1. All tasks live on the left.
2. Right-click a task to manage it.
3. Drag tasks into the planning views.
4. Use the right panel to edit notes and timing.

Contextual help should remain lightweight, using tooltips and small help icons.

## Error Handling

If a drag operation produces an invalid range, the task should snap back to its previous valid state.

If a copied task cannot be saved, the original task remains unchanged and a non-modal error is shown.

If theme settings become invalid, the app should fall back to a safe preset.

## Verification Plan

Verify:

- Existing tasks migrate into valid start and end date ranges.
- Right-click actions work for edit, duplicate, delete, complete, and clear schedule.
- Duplicated tasks copy notes and style but not completion or schedule.
- Week Gantt bars can be moved.
- Week Gantt bars can be resized from either edge.
- Month view remains readable with multiple tasks.
- Day hourly view accepts task placement.
- Notes and time edits persist after restart.
- Completion animation runs without breaking state.
- Theme preset changes affect the whole UI.
- Theme custom settings persist after restart.
- `swift test` passes.
- The macOS app builds and launches.
