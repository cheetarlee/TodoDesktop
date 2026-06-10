import SwiftUI
import TodoCore

struct FocusPanelView: View {
    @ObservedObject var store: TaskStore
    var localStore: LocalJSONStore
    var selectedTodoID: UUID?

    @StateObject private var timer = PomodoroTimer()
    @State private var ticker: Timer?
    @State private var selectedKind: PomodoroKind = .focus
    @State private var notificationStatus = "Not checked"

    private let notifications = NotificationScheduler()

    private var selectedTask: TodoItem? {
        store.todos.first { $0.id == selectedTodoID }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            Group {
                Text(selectedTask?.title ?? "Select a task")
                    .font(.title2)
                    .lineLimit(3)

                Text("Today's Pomodoros: \(store.todayCompletedPomodoroCount())")
                    .foregroundStyle(.secondary)
            }

            Divider()

            Picker("Session", selection: $selectedKind) {
                Text("Focus").tag(PomodoroKind.focus)
                Text("Short Break").tag(PomodoroKind.shortBreak)
                Text("Long Break").tag(PomodoroKind.longBreak)
            }
            .pickerStyle(.segmented)

            Text(formattedRemainingTime)
                .font(.system(size: 42, weight: .semibold, design: .rounded))
                .monospacedDigit()

            HStack {
                Button(timer.state == .paused ? "Resume" : "Start") {
                    startOrResume()
                }
                .disabled(selectedTodoID == nil)

                Button("Pause") {
                    timer.pause()
                }
                .disabled(timer.state != .running)

                Button("Reset") {
                    stopTicker()
                    timer.reset()
                }
                .disabled(timer.state == .idle)
            }

            Divider()

            ReminderSettingsView(
                preferences: Binding(
                    get: { store.preferences },
                    set: {
                        store.updatePreferences($0)
                        store.save(to: localStore)
                    }
                ),
                notificationStatus: notificationStatus,
                onRequestNotifications: requestNotifications,
                onScheduleReminder: scheduleReminder
            )

            if let message = store.lastErrorMessage {
                Text(message)
                    .foregroundStyle(.red)
                    .font(.caption)
            }

            Spacer()
        }
        .padding()
        .onAppear {
            refreshNotificationStatus()
        }
        .onDisappear {
            stopTicker()
            store.save(to: localStore)
        }
    }

    private var formattedRemainingTime: String {
        let minutes = timer.remainingSeconds / 60
        let seconds = timer.remainingSeconds % 60
        return String(format: "%02d:%02d", minutes, seconds)
    }

    private func durationSeconds(for kind: PomodoroKind) -> Int {
        switch kind {
        case .focus:
            return store.preferences.focusMinutes * 60
        case .shortBreak:
            return store.preferences.shortBreakMinutes * 60
        case .longBreak:
            return store.preferences.longBreakMinutes * 60
        }
    }

    private func startOrResume() {
        if timer.state == .paused {
            timer.resume()
            startTicker()
            return
        }

        guard let id = selectedTodoID else { return }
        timer.start(todoID: id, kind: selectedKind, durationSeconds: durationSeconds(for: selectedKind))
        startTicker()
    }

    private func startTicker() {
        stopTicker()
        ticker = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { _ in
            if let session = timer.tick() {
                store.recordPomodoro(session)
                store.save(to: localStore)
                stopTicker()
                Task {
                    await notifications.schedulePomodoroComplete()
                }
            }
        }
    }

    private func stopTicker() {
        ticker?.invalidate()
        ticker = nil
    }

    private func refreshNotificationStatus() {
        guard notifications.isAvailable else {
            notificationStatus = "unavailable in terminal run"
            return
        }

        Task {
            let status = await notifications.authorizationStatus()
            await MainActor.run {
                notificationStatus = String(describing: status)
            }
        }
    }

    private func requestNotifications() {
        Task {
            let granted = await notifications.requestAuthorization()
            await MainActor.run {
                notificationStatus = granted ? "authorized" : "not authorized"
            }
        }
    }

    private func scheduleReminder() {
        Task {
            if store.preferences.dailyReminderEnabled {
                await notifications.scheduleDailyReminder(
                    hour: store.preferences.dailyReminderHour,
                    minute: store.preferences.dailyReminderMinute
                )
            } else {
                notifications.cancelDailyReminder()
            }
        }
    }
}

private struct ReminderSettingsView: View {
    @Binding var preferences: ReminderPreferences
    var notificationStatus: String
    var onRequestNotifications: () -> Void
    var onScheduleReminder: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Daily Flow")
                .font(.headline)

            Toggle("Show Today on launch", isOn: $preferences.startupConfirmationEnabled)

            Toggle("Daily reminder", isOn: Binding(
                get: { preferences.dailyReminderEnabled },
                set: {
                    preferences.dailyReminderEnabled = $0
                    onScheduleReminder()
                }
            ))

            HStack {
                Stepper("Hour: \(preferences.dailyReminderHour)", value: $preferences.dailyReminderHour, in: 0...23)
                Stepper("Minute: \(preferences.dailyReminderMinute)", value: $preferences.dailyReminderMinute, in: 0...59)
            }

            HStack {
                Stepper("Focus \(preferences.focusMinutes)m", value: $preferences.focusMinutes, in: 1...120)
                Stepper("Short \(preferences.shortBreakMinutes)m", value: $preferences.shortBreakMinutes, in: 1...30)
                Stepper("Long \(preferences.longBreakMinutes)m", value: $preferences.longBreakMinutes, in: 1...60)
            }

            HStack {
                Text("Notifications: \(notificationStatus)")
                    .foregroundStyle(.secondary)
                Button("Request") {
                    onRequestNotifications()
                }
            }
            .font(.caption)
        }
    }
}
