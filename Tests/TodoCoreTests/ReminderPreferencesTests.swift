import XCTest
@testable import TodoCore

final class ReminderPreferencesTests: XCTestCase {
    func testDefaultPreferencesMatchFirstVersionBehavior() {
        let preferences = ReminderPreferences.defaults

        XCTAssertTrue(preferences.startupConfirmationEnabled)
        XCTAssertFalse(preferences.dailyReminderEnabled)
        XCTAssertEqual(preferences.dailyReminderHour, 9)
        XCTAssertEqual(preferences.dailyReminderMinute, 0)
        XCTAssertEqual(preferences.focusMinutes, 25)
        XCTAssertEqual(preferences.shortBreakMinutes, 5)
        XCTAssertEqual(preferences.longBreakMinutes, 15)
    }
}
