import SwiftUI
import TodoCore

enum TaskPoolFilter: String, CaseIterable, Identifiable {
    case all = "All"
    case today = "Today"
    case unscheduled = "Inbox"
    case scheduled = "Planned"
    case completed = "Done"

    var id: String { rawValue }

    func title(_ language: AppLanguage) -> String {
        switch (self, language) {
        case (.all, .zh):
            return "全部"
        case (.today, .zh):
            return "今天"
        case (.unscheduled, .zh):
            return "待排期"
        case (.scheduled, .zh):
            return "已排期"
        case (.completed, .zh):
            return "完成"
        case (.all, .en):
            return "All"
        case (.today, .en):
            return "Today"
        case (.unscheduled, .en):
            return "Inbox"
        case (.scheduled, .en):
            return "Planned"
        case (.completed, .en):
            return "Done"
        }
    }
}

struct TaskListView: View {
    @ObservedObject var store: TaskStore
    var localStore: LocalJSONStore
    @Binding var selectedTodoID: UUID?
    var theme: PlanningTheme
    var language: AppLanguage
    var showsSetupPanel: Bool
    var onShowGuide: () -> Void
    var onHide: () -> Void

    @State private var draftTitle = ""
    @State private var selectedQuadrant: TaskQuadrant = .importantUrgent
    @State private var filter: TaskPoolFilter = .all
    @State private var searchText = ""
    @State private var editingTaskID: UUID?
    @State private var editingTitle = ""
    @FocusState private var isAddFieldFocused: Bool

    private var tasks: [TodoItem] {
        switch filter {
        case .all:
            return store.todos
        case .today:
            return store.todayTasks
        case .unscheduled:
            return store.unscheduledTasks
        case .scheduled:
            return store.scheduledTasks
        case .completed:
            return store.completedTasks
        }
    }

    private var visibleTasks: [TodoItem] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        let filteredTasks: [TodoItem]
        if query.isEmpty {
            filteredTasks = tasks
        } else {
            filteredTasks = tasks.filter { task in
                searchableText(for: task)
                    .localizedCaseInsensitiveContains(query)
            }
        }

        return filteredTasks
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label(UIString.tasks(language), systemImage: "sparkles")
                    .font(.headline.weight(.semibold))
                    .lineLimit(1)
                Spacer()
                Button(action: onShowGuide) {
                    Image(systemName: "questionmark.circle")
                }
                .buttonStyle(.plain)
                .foregroundStyle(.secondary)
                .help(UIString.help(language))
                Button(action: onHide) {
                    Image(systemName: "chevron.up")
                }
                .buttonStyle(.plain)
                .foregroundStyle(.secondary)
                .help(UIString.hide(language))
            }

            HStack(alignment: .top, spacing: 12) {
                if showsSetupPanel {
                    taskSettingsPanel
                        .frame(width: 330)
                }

                taskListPanel
                    .frame(minWidth: 280, maxWidth: .infinity, maxHeight: .infinity)
            }

            Spacer(minLength: 0)
        }
        .padding(12)
        .softPanel(theme.panelBackground)
        .onAppear {
            isAddFieldFocused = true
        }
    }

    private var taskSettingsPanel: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(UIString.taskSetup(language), systemImage: "slider.horizontal.3")
                .font(.caption.weight(.semibold))
                .foregroundStyle(theme.ink)
                .lineLimit(1)

            HStack(spacing: 8) {
                TextField(UIString.addTask(language), text: $draftTitle)
                    .textFieldStyle(.roundedBorder)
                    .focused($isAddFieldFocused)
                    .onSubmit(addTask)

                Button {
                    addTask()
                } label: {
                    Image(systemName: "plus.circle.fill")
                }
                .buttonStyle(.borderless)
                .foregroundStyle(theme.accent)
                .disabled(draftTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                .help(UIString.addTask(language))
            }

            QuadrantPicker(selectedQuadrant: $selectedQuadrant, theme: theme, language: language)
        }
        .padding(10)
        .background(Color.white.opacity(0.34))
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
    }

    private var taskListPanel: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .center, spacing: 8) {
                Label(UIString.taskList(language), systemImage: "list.bullet")
                    .font(.caption.weight(.semibold))
                    .lineLimit(1)

                Spacer()

                HStack(spacing: 8) {
                    Image(systemName: "magnifyingglass")
                        .foregroundStyle(.secondary)

                    TextField(UIString.search(language), text: $searchText)
                        .textFieldStyle(.plain)

                    if !searchText.isEmpty {
                        Button {
                            searchText = ""
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                        }
                        .buttonStyle(.plain)
                        .foregroundStyle(.secondary)
                        .help(language == .zh ? "清除搜索" : "Clear search")
                    }
                }
                .frame(maxWidth: showsSetupPanel ? 190 : 240)
                .padding(.horizontal, 10)
                .padding(.vertical, 7)
                .background(Color.white.opacity(0.68))
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            }

            Picker(UIString.filter(language), selection: $filter) {
                ForEach(TaskPoolFilter.allCases) { filter in
                    Text(filter.title(language)).tag(filter)
                }
            }
            .pickerStyle(.segmented)
            .frame(maxWidth: showsSetupPanel ? 320 : .infinity)

            ScrollView {
                LazyVStack(spacing: 8) {
                    if visibleTasks.isEmpty {
                        EmptyTaskPoolView(hasSearch: !searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, theme: theme, language: language)
                            .padding(.top, 16)
                    }

                    ForEach(visibleTasks) { task in
                        taskRow(task)
                    }
                }
                .animation(PlanningTheme.softAnimation, value: visibleTasks)
            }
        }
    }

    private func taskRow(_ task: TodoItem) -> some View {
        VStack(spacing: 0) {
            TaskPoolRow(task: task, isSelected: selectedTodoID == task.id, theme: theme, language: language) {
                store.setCompleted(id: task.id, isCompleted: !task.isCompleted)
                persist()
            } onUpdateQuadrant: { quadrant in
                store.updateQuadrant(id: task.id, quadrant: quadrant)
                persist()
            } onStartEditing: {
                editingTaskID = task.id
                editingTitle = task.title
            } onDuplicate: {
                if let newID = store.duplicateTask(id: task.id) {
                    selectedTodoID = newID
                    persist()
                }
            } onDelete: {
                store.deleteTask(id: task.id)
                clearSelectionIfNeeded(deletedID: task.id)
                persist()
            } onClearSchedule: {
                store.clearDateRange(id: task.id)
                persist()
            }
            .onTapGesture {
                selectedTodoID = task.id
            }
            .onDrag {
                NSItemProvider(object: task.dragPayloadString as NSString)
            }
            .contextMenu {
                Button(UIString.editTitle(language)) {
                    selectedTodoID = task.id
                    editingTaskID = task.id
                    editingTitle = task.title
                }
                Button(UIString.duplicate(language)) {
                    if let newID = store.duplicateTask(id: task.id) {
                        selectedTodoID = newID
                        persist()
                    }
                }
                Button(task.isCompleted ? UIString.markIncomplete(language) : UIString.markComplete(language)) {
                    store.setCompleted(id: task.id, isCompleted: !task.isCompleted)
                    persist()
                }
                Button(UIString.clearSchedule(language)) {
                    store.clearDateRange(id: task.id)
                    persist()
                }
                Menu(UIString.category(language)) {
                    ForEach(TaskQuadrant.allCases) { quadrant in
                        Button(UIString.quadrant(quadrant, language)) {
                            store.updateQuadrant(id: task.id, quadrant: quadrant)
                            persist()
                        }
                    }
                }
                Divider()
                Button(UIString.delete(language), role: .destructive) {
                    store.deleteTask(id: task.id)
                    clearSelectionIfNeeded(deletedID: task.id)
                    persist()
                }
            }

            if editingTaskID == task.id {
                InlineTaskEditor(
                    title: $editingTitle,
                    onSave: {
                        store.updateTitle(id: task.id, title: editingTitle)
                        editingTaskID = nil
                        persist()
                    },
                    onCancel: {
                        editingTaskID = nil
                    },
                    theme: theme,
                    language: language
                )
                .padding(.top, 4)
                .padding(.horizontal, 8)
            }
        }
    }

    private func addTask() {
        guard let id = store.addTask(title: draftTitle, isToday: false, quadrant: selectedQuadrant) else { return }
        selectedTodoID = id
        draftTitle = ""
        persist()
    }

    private func persist() {
        store.save(to: localStore)
    }

    private func clearSelectionIfNeeded(deletedID: UUID) {
        if selectedTodoID == deletedID {
            selectedTodoID = nil
        }
    }

    private func searchableText(for task: TodoItem) -> String {
        [
            task.title,
            task.notes,
            task.quadrant.label,
            task.startDate?.formatted(date: .abbreviated, time: .omitted),
            task.endDate?.formatted(date: .abbreviated, time: .omitted),
            task.isCompleted ? "done completed" : "open active"
        ]
        .compactMap { $0 }
        .joined(separator: " ")
    }
}

private struct QuadrantPicker: View {
    @Binding var selectedQuadrant: TaskQuadrant
    var theme: PlanningTheme
    var language: AppLanguage

    var body: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 6) {
            ForEach(TaskQuadrant.allCases) { quadrant in
                Button {
                    selectedQuadrant = quadrant
                } label: {
                    HStack(spacing: 5) {
                        PetBadgeView(quadrant: quadrant, state: .notStarted, theme: theme, size: 18)
                        Text(UIString.quadrant(quadrant, language))
                            .font(.caption.weight(.semibold))
                            .lineLimit(1)
                            .truncationMode(.tail)
                        Spacer(minLength: 0)
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 5)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(selectedQuadrant == quadrant ? theme.accent.opacity(0.18) : Color.white.opacity(0.58))
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .stroke(selectedQuadrant == quadrant ? theme.accent.opacity(0.55) : .clear, lineWidth: 1)
                    }
                }
                .buttonStyle(.plain)
                .help(UIString.quadrant(quadrant, language))
            }
        }
    }
}

private struct EmptyTaskPoolView: View {
    var hasSearch: Bool
    var theme: PlanningTheme
    var language: AppLanguage

    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: hasSearch ? "magnifyingglass.circle" : "tray")
                .font(.largeTitle)
                .foregroundStyle(theme.lavender)
            Text(hasSearch ? UIString.noMatchingTasks(language) : UIString.noTasks(language))
                .font(.headline)
            Text(hasSearch ? UIString.noMatchingHint(language) : UIString.noTasksHint(language))
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(18)
    }
}

private struct TaskPoolRow: View {
    var task: TodoItem
    var isSelected: Bool
    var theme: PlanningTheme
    var language: AppLanguage
    var onToggleComplete: () -> Void
    var onUpdateQuadrant: (TaskQuadrant) -> Void
    var onStartEditing: () -> Void
    var onDuplicate: () -> Void
    var onDelete: () -> Void
    var onClearSchedule: () -> Void
    @State private var showCelebration = false

    var body: some View {
        ZStack {
            HStack(spacing: 8) {
                Menu {
                    ForEach(TaskQuadrant.allCases) { quadrant in
                        Button(UIString.quadrant(quadrant, language)) {
                            onUpdateQuadrant(quadrant)
                        }
                    }
                } label: {
                    PetBadgeView(quadrant: task.quadrant, state: task.visualState(), theme: theme, size: 22)
                }
                .menuStyle(.borderlessButton)
                .fixedSize()
                .help(language == .zh ? "修改任务分类" : "Change task category")

                Button {
                    withAnimation(PlanningTheme.softAnimation) {
                        if !task.isCompleted {
                            showCelebration = true
                        }
                        onToggleComplete()
                    }
                } label: {
                    Image(systemName: iconName)
                        .foregroundStyle(iconColor)
                        .font(.title3)
                }
                .buttonStyle(.plain)
                .help(task.isCompleted ? UIString.markIncomplete(language) : UIString.markComplete(language))

                VStack(alignment: .leading, spacing: 4) {
                    Text(task.title)
                        .font(.callout.weight(.medium))
                        .strikethrough(task.isCompleted)
                        .lineLimit(1)
                        .truncationMode(.tail)

                    HStack(spacing: 6) {
                        if let startDate = task.startDate, let endDate = task.endDate {
                            Label(formattedRange(start: startDate, end: endDate), systemImage: "calendar")
                                .font(.caption2)
                                .padding(.horizontal, 7)
                                .padding(.vertical, 3)
                                .background(theme.butter.opacity(0.45))
                                .clipShape(Capsule())
                                .lineLimit(1)
                                .fixedSize(horizontal: true, vertical: false)
                        } else {
                            Label(UIString.dragToPlan(language), systemImage: "hand.draw")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                                .fixedSize(horizontal: true, vertical: false)
                        }

                    }
                    .lineLimit(1)
                }

                Spacer()

                HStack(spacing: 8) {
                    Button(action: onStartEditing) {
                        Image(systemName: "pencil")
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(theme.ink.opacity(0.7))
                    .help(UIString.rename(language))

                    Button(action: onDuplicate) {
                        Image(systemName: "plus.square.on.square")
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(theme.lavender)
                    .help(UIString.duplicate(language))

                    Button(action: onDelete) {
                        Image(systemName: "trash")
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(theme.accent)
                    .help(UIString.delete(language))

                    if task.startDate != nil || task.endDate != nil {
                        Button(action: onClearSchedule) {
                            Image(systemName: "calendar.badge.minus")
                        }
                        .buttonStyle(.plain)
                        .foregroundStyle(theme.butter.opacity(0.95))
                        .help(UIString.clearSchedule(language))
                    }
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .background(rowBackground)
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .stroke(isSelected ? theme.accent.opacity(0.75) : .clear, lineWidth: 2)
            }

            if showCelebration {
                CompletionBurst(theme: theme)
                    .allowsHitTesting(false)
                    .transition(.scale.combined(with: .opacity))
            }
        }
        .onChange(of: task.isCompleted) { isCompleted in
            guard isCompleted else { return }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
                withAnimation(.easeOut(duration: 0.35)) {
                    showCelebration = false
                }
            }
        }
    }

    private var iconName: String {
        if task.isCompleted { return "checkmark.circle.fill" }
        if task.startDate != nil || task.endDate != nil { return "calendar.badge.clock" }
        return "circle.dotted"
    }

    private var iconColor: Color {
        if task.isCompleted { return theme.mint }
        if task.startDate != nil || task.endDate != nil { return theme.lavender }
        return theme.accent
    }

    private var rowBackground: Color {
        isSelected ? theme.accent.opacity(0.16) : Color.white.opacity(0.72)
    }

    private func formattedRange(start: Date, end: Date) -> String {
        let startText = start.formatted(date: .abbreviated, time: .omitted)
        let endText = end.formatted(date: .abbreviated, time: .omitted)
        return startText == endText ? startText : "\(startText) - \(endText)"
    }
}

private struct CompletionBurst: View {
    var theme: PlanningTheme

    var body: some View {
        ZStack {
            ForEach(0..<8, id: \.self) { index in
                Circle()
                    .fill(index.isMultiple(of: 2) ? theme.butter : theme.mint)
                    .frame(width: 8, height: 8)
                    .offset(x: CGFloat(index - 4) * 18, y: CGFloat((index % 3) - 1) * 12)
                Image(systemName: "sparkle")
                    .font(.caption)
                    .foregroundStyle(theme.accent)
                    .offset(x: CGFloat(index - 4) * 14, y: CGFloat((index % 2 == 0 ? -1 : 1) * 16))
            }
        }
        .scaleEffect(1.1)
    }
}

private struct InlineTaskEditor: View {
    @Binding var title: String
    var onSave: () -> Void
    var onCancel: () -> Void
    var theme: PlanningTheme
    var language: AppLanguage
    @FocusState private var isFocused: Bool

    var body: some View {
        HStack(spacing: 8) {
            TextField(UIString.rename(language), text: $title)
                .textFieldStyle(.roundedBorder)
                .focused($isFocused)
                .onSubmit(onSave)

            Button(action: onSave) {
                Image(systemName: "checkmark.circle.fill")
            }
            .buttonStyle(.plain)
            .foregroundStyle(theme.mint)
            .disabled(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)

            Button(action: onCancel) {
                Image(systemName: "xmark.circle.fill")
            }
            .buttonStyle(.plain)
            .foregroundStyle(theme.accent)
        }
        .padding(10)
        .background(Color.white.opacity(0.78))
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .onAppear {
            isFocused = true
        }
    }
}
