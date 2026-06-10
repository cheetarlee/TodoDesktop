import XCTest
@testable import TodoCore

final class PomodoroTimerTests: XCTestCase {
    func testStartPauseResumeResetAndComplete() {
        let todoID = UUID()
        let timer = PomodoroTimer()

        timer.start(todoID: todoID, kind: .focus, durationSeconds: 3)
        XCTAssertEqual(timer.state, .running)
        XCTAssertEqual(timer.remainingSeconds, 3)

        timer.pause()
        XCTAssertEqual(timer.state, .paused)
        XCTAssertNil(timer.tick())

        timer.resume()
        XCTAssertEqual(timer.state, .running)
        XCTAssertNil(timer.tick())
        XCTAssertNil(timer.tick())
        let completed = timer.tick()

        XCTAssertEqual(timer.state, .idle)
        XCTAssertEqual(completed?.todoID, todoID)
        XCTAssertEqual(completed?.kind, .focus)
        XCTAssertTrue(completed?.isCompleted == true)

        timer.start(todoID: todoID, kind: .shortBreak, durationSeconds: 10)
        timer.reset()
        XCTAssertEqual(timer.state, .idle)
        XCTAssertEqual(timer.remainingSeconds, 0)
    }
}
