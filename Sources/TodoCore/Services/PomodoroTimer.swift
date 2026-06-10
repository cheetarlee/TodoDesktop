import Combine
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

    public func start(todoID: UUID, kind: PomodoroKind, durationSeconds: Int, now: Date = Date()) {
        activeTodoID = todoID
        activeKind = kind
        startedAt = now
        remainingSeconds = max(1, durationSeconds)
        state = .running
    }

    public func pause() {
        guard state == .running else { return }
        state = .paused
    }

    public func resume() {
        guard state == .paused else { return }
        state = .running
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

        let session = PomodoroSession(
            todoID: todoID,
            startedAt: startedAt ?? now,
            endedAt: now,
            kind: activeKind,
            isCompleted: true
        )
        reset()
        return session
    }
}
