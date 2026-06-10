import Foundation
import TodoCore

enum AppLanguage: String, CaseIterable, Identifiable {
    case zh
    case en

    var id: String { rawValue }

    var name: String {
        switch self {
        case .zh:
            return "中文"
        case .en:
            return "English"
        }
    }

    var locale: Locale {
        switch self {
        case .zh:
            return Locale(identifier: "zh_Hans")
        case .en:
            return Locale(identifier: "en_US")
        }
    }
}

enum UIString {
    static func calendar(_ language: AppLanguage) -> String { language == .zh ? "日历" : "Calendar" }
    static func tasks(_ language: AppLanguage) -> String { language == .zh ? "任务" : "Tasks" }
    static func addTask(_ language: AppLanguage) -> String { language == .zh ? "添加任务" : "Add task" }
    static func search(_ language: AppLanguage) -> String { language == .zh ? "搜索" : "Search" }
    static func filter(_ language: AppLanguage) -> String { language == .zh ? "筛选" : "Filter" }
    static func view(_ language: AppLanguage) -> String { language == .zh ? "视图" : "View" }
    static func week(_ language: AppLanguage) -> String { language == .zh ? "周" : "Week" }
    static func month(_ language: AppLanguage) -> String { language == .zh ? "月" : "Month" }
    static func today(_ language: AppLanguage) -> String { language == .zh ? "今天" : "Today" }
    static func thisMonth(_ language: AppLanguage) -> String { language == .zh ? "本月" : "This month" }
    static func previousWeek(_ language: AppLanguage) -> String { language == .zh ? "上一周" : "Previous week" }
    static func nextWeek(_ language: AppLanguage) -> String { language == .zh ? "下一周" : "Next week" }
    static func previousMonth(_ language: AppLanguage) -> String { language == .zh ? "上一月" : "Previous month" }
    static func nextMonth(_ language: AppLanguage) -> String { language == .zh ? "下一月" : "Next month" }
    static func jumpWeek(_ language: AppLanguage) -> String { language == .zh ? "回到本周" : "Jump back to this week" }
    static func jumpMonth(_ language: AppLanguage) -> String { language == .zh ? "回到本月" : "Jump back to this month" }
    static func category(_ language: AppLanguage) -> String { language == .zh ? "分类" : "Category" }
    static func start(_ language: AppLanguage) -> String { language == .zh ? "开始" : "Start" }
    static func end(_ language: AppLanguage) -> String { language == .zh ? "结束" : "End" }
    static func completed(_ language: AppLanguage) -> String { language == .zh ? "已完成" : "Completed" }
    static func notes(_ language: AppLanguage) -> String { language == .zh ? "备注" : "Notes" }
    static func unscheduled(_ language: AppLanguage) -> String { language == .zh ? "未排期" : "Unscheduled" }
    static func more(_ count: Int, _ language: AppLanguage) -> String { language == .zh ? "+\(count) 项" : "+\(count) more" }
    static func editTitle(_ language: AppLanguage) -> String { language == .zh ? "修改标题" : "Edit title" }
    static func duplicate(_ language: AppLanguage) -> String { language == .zh ? "复制" : "Duplicate" }
    static func markIncomplete(_ language: AppLanguage) -> String { language == .zh ? "标记未完成" : "Mark incomplete" }
    static func markComplete(_ language: AppLanguage) -> String { language == .zh ? "标记完成" : "Mark complete" }
    static func clearSchedule(_ language: AppLanguage) -> String { language == .zh ? "清除排期" : "Clear schedule" }
    static func delete(_ language: AppLanguage) -> String { language == .zh ? "删除" : "Delete" }
    static func rename(_ language: AppLanguage) -> String { language == .zh ? "重命名" : "Rename" }
    static func dragToPlan(_ language: AppLanguage) -> String { language == .zh ? "拖到日历" : "Drag to plan" }
    static func noMatchingTasks(_ language: AppLanguage) -> String { language == .zh ? "没有匹配任务" : "No matching tasks" }
    static func noTasks(_ language: AppLanguage) -> String { language == .zh ? "暂无任务" : "No tasks here" }
    static func noMatchingHint(_ language: AppLanguage) -> String { language == .zh ? "换个关键词试试。" : "Try a different word." }
    static func noTasksHint(_ language: AppLanguage) -> String { language == .zh ? "添加一个任务开始计划。" : "Add a task to start planning." }
    static func saved(_ language: AppLanguage) -> String { language == .zh ? "已保存" : "Saved" }
    static func ready(_ language: AppLanguage) -> String { language == .zh ? "就绪" : "Ready" }
    static func saveFailed(_ language: AppLanguage) -> String { language == .zh ? "保存失败" : "Save failed" }
    static func language(_ language: AppLanguage) -> String { language == .zh ? "语言" : "Language" }
    static func theme(_ language: AppLanguage) -> String { language == .zh ? "主题" : "Theme" }
    static func hide(_ language: AppLanguage) -> String { language == .zh ? "隐藏" : "Hide" }
    static func showTasks(_ language: AppLanguage) -> String { language == .zh ? "显示任务板块" : "Show tasks" }
    static func showCalendar(_ language: AppLanguage) -> String { language == .zh ? "显示日历板块" : "Show calendar" }
    static func petGuide(_ language: AppLanguage) -> String { language == .zh ? "宠物图标说明" : "Pet guide" }
    static func taskSetup(_ language: AppLanguage) -> String { language == .zh ? "任务设置" : "Task setup" }
    static func taskList(_ language: AppLanguage) -> String { language == .zh ? "任务列表" : "Task list" }
    static func help(_ language: AppLanguage) -> String { language == .zh ? "使用说明" : "Help" }

    static func quadrant(_ quadrant: TaskQuadrant, _ language: AppLanguage) -> String {
        switch (quadrant, language) {
        case (.importantUrgent, .zh):
            return "重要紧急"
        case (.important, .zh):
            return "重要"
        case (.urgent, .zh):
            return "紧急"
        case (.later, .zh):
            return "稍后"
        case (.importantUrgent, .en):
            return "Do Now"
        case (.important, .en):
            return "Important"
        case (.urgent, .en):
            return "Urgent"
        case (.later, .en):
            return "Later"
        }
    }

    static func weekday(_ indexFromMonday: Int, _ language: AppLanguage) -> String {
        let zh = ["周一", "周二", "周三", "周四", "周五", "周六", "周日"]
        let en = ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]
        return language == .zh ? zh[indexFromMonday % 7] : en[indexFromMonday % 7]
    }
}
