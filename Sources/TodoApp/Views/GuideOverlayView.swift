import SwiftUI

struct GuideOverlayView: View {
    @Binding var isPresented: Bool
    var theme: PlanningTheme
    var language: AppLanguage

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack {
                Image(systemName: "sparkles")
                    .foregroundStyle(theme.accent)
                Text(language == .zh ? "欢迎来到计划桌面" : "Welcome to your planning desk")
                    .font(.title2.weight(.semibold))
            }

            GuideRow(icon: "pawprint", title: language == .zh ? "选择宠物分类" : "Pick a pet category", text: language == .zh ? "添加任务前选择四象限分类，小宠物会标记任务类型。" : "Choose a quadrant before adding a task. The small pet badge marks its category.", theme: theme)
            GuideRow(icon: "tray.full", title: language == .zh ? "上方管理任务" : "Manage tasks on top", text: language == .zh ? "在上方区域重命名、复制、完成、删除或拖拽任务。" : "Rename, duplicate, finish, delete, or drag tasks from the top board.", theme: theme)
            GuideRow(icon: "calendar.badge.plus", title: language == .zh ? "拖拽排期" : "Drag to schedule", text: language == .zh ? "把任务拖到日期上。跨日任务会显示成横向条。" : "Drop a task onto a day. Multi-day tasks appear as one bar crossing the calendar.", theme: theme)
            GuideRow(icon: "arrow.left.and.right", title: language == .zh ? "直接调整日期" : "Resize dates directly", text: language == .zh ? "拖动任务条左侧修改开始日期，拖动右侧修改结束日期。" : "Drag the left bar handle to change the start date, or the right handle to change the end date.", theme: theme)
            GuideRow(icon: "note.text", title: language == .zh ? "悬停查看详情" : "Hover for details", text: language == .zh ? "鼠标停留 3 秒后显示详情，可编辑备注、分类、日期和完成状态。" : "Hover a calendar task bar for 3 seconds to edit notes, category, dates, and completion.", theme: theme)

            HStack {
                Spacer()
                Button(language == .zh ? "开始计划" : "Start planning") {
                    isPresented = false
                }
                .keyboardShortcut(.defaultAction)
            }
        }
        .padding(24)
        .frame(width: 460)
        .background(theme.panelBackground)
    }
}

private struct GuideRow: View {
    var icon: String
    var title: String
    var text: String
    var theme: PlanningTheme

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .frame(width: 28)
                .foregroundStyle(theme.accent)
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.headline)
                Text(text)
                    .foregroundStyle(.secondary)
            }
        }
    }
}
