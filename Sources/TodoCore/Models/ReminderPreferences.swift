import Foundation

public struct ReminderPreferences: Codable, Equatable {
    public var startupConfirmationEnabled: Bool
    public var dailyReminderEnabled: Bool
    public var dailyReminderHour: Int
    public var dailyReminderMinute: Int
    public var focusMinutes: Int
    public var shortBreakMinutes: Int
    public var longBreakMinutes: Int

    public init(
        startupConfirmationEnabled: Bool,
        dailyReminderEnabled: Bool,
        dailyReminderHour: Int,
        dailyReminderMinute: Int,
        focusMinutes: Int,
        shortBreakMinutes: Int,
        longBreakMinutes: Int
    ) {
        self.startupConfirmationEnabled = startupConfirmationEnabled
        self.dailyReminderEnabled = dailyReminderEnabled
        self.dailyReminderHour = dailyReminderHour
        self.dailyReminderMinute = dailyReminderMinute
        self.focusMinutes = focusMinutes
        self.shortBreakMinutes = shortBreakMinutes
        self.longBreakMinutes = longBreakMinutes
    }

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
