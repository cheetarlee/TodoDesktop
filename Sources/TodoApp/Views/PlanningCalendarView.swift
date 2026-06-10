import SwiftUI
import TodoCore

struct PlanningCalendarView: View {
    @ObservedObject var store: TaskStore
    var localStore: LocalJSONStore
    @Binding var selectedTodoID: UUID?
    @Binding var mode: CalendarMode
    var theme: PlanningTheme
    var language: AppLanguage
    var onHide: () -> Void

    @State private var weekOffset = 0
    @State private var monthOffset = 0

    private let calendar = Calendar.current

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            header

            switch mode {
            case .week:
                RangeBoard(
                    titleColumnWidth: 0,
                    dateRows: [weekDates],
                    store: store,
                    localStore: localStore,
                    focusedMonth: nil,
                    selectedTodoID: $selectedTodoID,
                    theme: theme,
                    language: language,
                    onDropTask: handleDropPayload(_:on:)
                )
            case .month:
                VStack(alignment: .leading, spacing: 10) {
                    Text(monthTitle)
                        .font(.headline)
                        .foregroundStyle(theme.ink)
                        .lineLimit(1)

                    RangeBoard(
                        titleColumnWidth: 0,
                        dateRows: monthWeeks,
                        store: store,
                        localStore: localStore,
                        focusedMonth: focusedMonth,
                        selectedTodoID: $selectedTodoID,
                        theme: theme,
                        language: language,
                        onDropTask: handleDropPayload(_:on:)
                    )
                }
            }
        }
        .padding(16)
        .softPanel(theme.panelBackground)
        .animation(PlanningTheme.softAnimation, value: store.todos)
    }

    private var header: some View {
        HStack {
            Label(UIString.calendar(language), systemImage: "calendar")
                .font(.headline.weight(.semibold))
                .lineLimit(1)
                .layoutPriority(2)

            Spacer()

            HStack(spacing: 6) {
                Text(UIString.view(language))
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .fixedSize(horizontal: true, vertical: false)

                Picker(UIString.view(language), selection: $mode) {
                    ForEach(CalendarMode.allCases) { mode in
                        Text(mode.title(language)).tag(mode)
                    }
                }
                .pickerStyle(.segmented)
                .frame(width: language == .zh ? 96 : 118)
            }
            .layoutPriority(2)

            HStack(spacing: 8) {
                Button {
                    moveBackward()
                } label: {
                    Image(systemName: "chevron.left")
                }
                .help(previousLabel)

                Button(anchorLabel) {
                    resetAnchor()
                }
                .lineLimit(1)
                .fixedSize(horizontal: true, vertical: false)
                .help(anchorHelpLabel)

                Button {
                    moveForward()
                } label: {
                    Image(systemName: "chevron.right")
                }
                .help(nextLabel)
            }
            .buttonStyle(.bordered)

            Button(action: onHide) {
                Image(systemName: "chevron.down")
            }
            .buttonStyle(.plain)
            .foregroundStyle(.secondary)
            .help(UIString.hide(language))
        }
    }

    private var weekDates: [Date] {
        let today = calendar.startOfDay(for: Date())
        let weekday = calendar.component(.weekday, from: today)
        let daysFromMonday = (weekday + 5) % 7
        let currentMonday = calendar.date(byAdding: .day, value: -daysFromMonday, to: today) ?? today
        let start = calendar.date(byAdding: .day, value: weekOffset * 7, to: currentMonday) ?? currentMonday
        return (0..<7).compactMap { calendar.date(byAdding: .day, value: $0, to: start) }
    }

    private var focusedMonth: Date {
        calendar.date(byAdding: .month, value: monthOffset, to: Date()) ?? Date()
    }

    private var monthDates: [Date] {
        let interval = calendar.dateInterval(of: .month, for: focusedMonth)
        let start = interval?.start ?? focusedMonth
        let weekdayOffset = (calendar.component(.weekday, from: start) - calendar.firstWeekday + 7) % 7
        let gridStart = calendar.date(byAdding: .day, value: -weekdayOffset, to: start) ?? start
        return (0..<42).compactMap { calendar.date(byAdding: .day, value: $0, to: gridStart) }
    }

    private var monthWeeks: [[Date]] {
        stride(from: 0, to: monthDates.count, by: 7).map { index in
            Array(monthDates[index..<min(index + 7, monthDates.count)])
        }
    }

    private var monthTitle: String {
        focusedMonth.formatted(.dateTime.year().month(.wide).locale(language.locale))
    }

    private var anchorLabel: String {
        mode == .month ? UIString.thisMonth(language) : UIString.today(language)
    }

    private var anchorHelpLabel: String {
        mode == .month ? UIString.jumpMonth(language) : UIString.jumpWeek(language)
    }

    private var previousLabel: String {
        mode == .month ? UIString.previousMonth(language) : UIString.previousWeek(language)
    }

    private var nextLabel: String {
        mode == .month ? UIString.nextMonth(language) : UIString.nextWeek(language)
    }

    private func handleDropPayload(_ payload: String, on date: Date) {
        let day = calendar.startOfDay(for: date)
        guard let dragPayload = TaskDragPayload(rawValue: payload) else { return }

        switch dragPayload {
        case let .start(id):
            guard let task = store.todos.first(where: { $0.id == id }) else { return }
            store.updateDateRange(id: id, start: day, end: task.endDate ?? day)
            selectedTodoID = id
        case let .end(id):
            guard let task = store.todos.first(where: { $0.id == id }) else { return }
            store.updateDateRange(id: id, start: task.startDate ?? day, end: day)
            selectedTodoID = id
        case let .move(id, durationDays):
            let end = calendar.date(byAdding: .day, value: durationDays - 1, to: day) ?? day
            store.updateDateRange(id: id, start: day, end: end)
            selectedTodoID = id
        case let .plain(id):
            store.scheduleTask(id: id, on: day)
            selectedTodoID = id
        }

        store.save(to: localStore)
    }

    private func moveBackward() {
        switch mode {
        case .week:
            weekOffset -= 1
        case .month:
            monthOffset -= 1
        }
    }

    private func moveForward() {
        switch mode {
        case .week:
            weekOffset += 1
        case .month:
            monthOffset += 1
        }
    }

    private func resetAnchor() {
        switch mode {
        case .week:
            weekOffset = 0
        case .month:
            monthOffset = 0
        }
    }
}

private struct RangeBoard: View {
    var titleColumnWidth: CGFloat
    var dateRows: [[Date]]
    @ObservedObject var store: TaskStore
    var localStore: LocalJSONStore
    var focusedMonth: Date?
    @Binding var selectedTodoID: UUID?
    var theme: PlanningTheme
    var language: AppLanguage
    var onDropTask: (String, Date) -> Void

    private let calendar = Calendar.current
    private let daySpacing: CGFloat = 8
    private let barHeight: CGFloat = 24
    private let visibleBarLimit = 4

    var body: some View {
        ScrollView {
            VStack(spacing: 10) {
                ForEach(Array(dateRows.enumerated()), id: \.offset) { _, dates in
                    row(for: dates)
                }
            }
            .padding(.vertical, 2)
        }
    }

    private func row(for dates: [Date]) -> some View {
        let rowTasks = tasksForRow(dates)
        let visibleTasks = Array(rowTasks.prefix(visibleBarLimit))
        let hiddenCount = max(0, rowTasks.count - visibleBarLimit)

        return VStack(spacing: 6) {
            HStack(spacing: daySpacing) {
                if titleColumnWidth > 0 {
                    Text(UIString.tasks(language))
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .frame(width: titleColumnWidth, alignment: .leading)
                        .lineLimit(1)
                }

                ForEach(dates, id: \.self) { date in
                    DateHeaderCell(date: date, focusedMonth: focusedMonth, theme: theme, language: language)
                }
            }

            HStack(spacing: daySpacing) {
                if titleColumnWidth > 0 {
                    VStack(alignment: .leading, spacing: 4) {
                        ForEach(visibleTasks) { task in
                            Text(task.title)
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(theme.ink)
                                .lineLimit(1)
                                .truncationMode(.tail)
                                .frame(height: barHeight)
                                .onTapGesture {
                                    selectedTodoID = task.id
                                }
                        }

                        if hiddenCount > 0 {
                            Text(UIString.more(hiddenCount, language))
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                        }
                    }
                    .frame(width: titleColumnWidth, alignment: .topLeading)
                }

                GeometryReader { proxy in
                    ZStack(alignment: .topLeading) {
                        HStack(spacing: daySpacing) {
                            ForEach(dates, id: \.self) { date in
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .fill(dayBackground(for: date))
                                    .overlay {
                                        DropHotspot(date: date, onDropTask: onDropTask)
                                    }
                            }
                        }

                        ForEach(Array(visibleTasks.enumerated()), id: \.element.id) { index, task in
                            if let range = visibleRange(for: task, in: dates) {
                                let dayWidth = (proxy.size.width - CGFloat(max(0, dates.count - 1)) * daySpacing) / CGFloat(max(dates.count, 1))
                                let offset = CGFloat(range.lowerBound) * (dayWidth + daySpacing)
                                let width = CGFloat(range.count) * dayWidth + CGFloat(max(0, range.count - 1)) * daySpacing

                                RangeTaskBar(
                                    task: task,
                                    store: store,
                                    localStore: localStore,
                                    dayWidth: dayWidth,
                                    daySpacing: daySpacing,
                                    isSelected: selectedTodoID == task.id,
                                    theme: theme,
                                    language: language
                                )
                                    .frame(width: width, height: barHeight)
                                    .offset(x: offset, y: CGFloat(index) * (barHeight + 4) + 8)
                                    .onTapGesture {
                                        selectedTodoID = task.id
                                    }
                                    .onDrag {
                                        NSItemProvider(object: task.dragPayloadString as NSString)
                                    }
                            }
                        }

                        if titleColumnWidth == 0 && hiddenCount > 0 {
                            Text(UIString.more(hiddenCount, language))
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(theme.ink.opacity(0.65))
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(theme.lavender.opacity(0.18))
                                .clipShape(Capsule())
                                .offset(x: 8, y: CGFloat(visibleTasks.count) * (barHeight + 4) + 8)
                        }
                    }
                }
                .frame(height: rowHeight(visibleCount: visibleTasks.count, hiddenCount: hiddenCount))
            }
        }
        .padding(8)
        .background(Color.white.opacity(0.36))
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private func rowHeight(visibleCount: Int, hiddenCount: Int) -> CGFloat {
        let hiddenRow: CGFloat = hiddenCount > 0 ? 24 : 0
        return max(50, CGFloat(visibleCount) * (barHeight + 4) + hiddenRow + 16)
    }

    private func tasksForRow(_ dates: [Date]) -> [TodoItem] {
        guard let firstDate = dates.first, let lastDate = dates.last else { return [] }
        let first = calendar.startOfDay(for: firstDate)
        let last = calendar.startOfDay(for: lastDate)

        return store.todos.filter { task in
            guard let startDate = task.startDate else { return false }
            let start = calendar.startOfDay(for: startDate)
            let end = calendar.startOfDay(for: task.endDate ?? startDate)
            return end >= first && start <= last
        }
    }

    private func visibleRange(for task: TodoItem, in dates: [Date]) -> ClosedRange<Int>? {
        guard let firstDate = dates.first,
              let lastDate = dates.last,
              let startDate = task.startDate else { return nil }

        let start = calendar.startOfDay(for: startDate)
        let end = calendar.startOfDay(for: task.endDate ?? startDate)
        let first = calendar.startOfDay(for: firstDate)
        let last = calendar.startOfDay(for: lastDate)

        guard end >= first, start <= last else { return nil }

        let clippedStart = max(start, first)
        let clippedEnd = min(end, last)
        let startIndex = calendar.dateComponents([.day], from: first, to: clippedStart).day ?? 0
        let endIndex = calendar.dateComponents([.day], from: first, to: clippedEnd).day ?? startIndex
        return startIndex...max(startIndex, endIndex)
    }

    private func dayBackground(for date: Date) -> Color {
        Calendar.current.isDateInToday(date) ? theme.butter.opacity(0.24) : Color.white.opacity(0.50)
    }
}

private struct DateHeaderCell: View {
    var date: Date
    var focusedMonth: Date?
    var theme: PlanningTheme
    var language: AppLanguage

    private var isCurrentMonth: Bool {
        guard let focusedMonth else { return true }
        return Calendar.current.isDate(date, equalTo: focusedMonth, toGranularity: .month)
    }

    var body: some View {
        VStack(spacing: 2) {
            if focusedMonth == nil {
                Text(weekdayText)
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            Text(date.formatted(.dateTime.day()))
                .font(focusedMonth == nil ? .headline : .caption.weight(.semibold))
                .foregroundStyle(isCurrentMonth ? theme.ink : theme.ink.opacity(0.30))
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, minHeight: focusedMonth == nil ? 42 : 28)
        .padding(.horizontal, 6)
        .background(Calendar.current.isDateInToday(date) ? theme.mint.opacity(0.24) : Color.white.opacity(isCurrentMonth ? 0.54 : 0.26))
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
    }

    private var weekdayText: String {
        let weekday = Calendar.current.component(.weekday, from: date)
        let indexFromMonday = (weekday + 5) % 7
        return UIString.weekday(indexFromMonday, language)
    }
}

private struct RangeTaskBar: View {
    var task: TodoItem
    @ObservedObject var store: TaskStore
    var localStore: LocalJSONStore
    var dayWidth: CGFloat
    var daySpacing: CGFloat
    var isSelected: Bool
    var theme: PlanningTheme
    var language: AppLanguage
    @State private var showsPopover = false
    @State private var isHoveringPopover = false
    @State private var resizeStartAnchor: Date?
    @State private var resizeEndAnchor: Date?
    @State private var hoverWorkItem: DispatchWorkItem?

    var body: some View {
        HStack(spacing: 5) {
            ResizeHandle(edge: .leading, theme: theme)
                .gesture(resizeGesture(edge: .leading))

            PetBadgeView(quadrant: task.quadrant, state: task.visualState(), theme: theme, size: 15)

            Text(task.title)
                .font(.caption2.weight(.semibold))
                .lineLimit(1)
                .truncationMode(.tail)
                .strikethrough(task.isCompleted)

            Spacer(minLength: 0)

            ResizeHandle(edge: .trailing, theme: theme)
                .gesture(resizeGesture(edge: .trailing))
        }
        .padding(.horizontal, 5)
        .foregroundStyle(task.isCompleted ? theme.ink.opacity(0.48) : Color.white)
        .background(barColor)
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(isSelected ? theme.ink.opacity(0.30) : .clear, lineWidth: 1.5)
        }
        .opacity(task.isCompleted ? 0.72 : 1)
        .onHover { hovering in
            if hovering {
                schedulePopover()
            } else {
                hoverWorkItem?.cancel()
                hoverWorkItem = nil
                closePopoverAfterDelay()
            }
        }
        .popover(isPresented: $showsPopover, arrowEdge: .top) {
            TaskHoverPopover(
                task: task,
                store: store,
                localStore: localStore,
                theme: theme,
                language: language,
                isPresented: $showsPopover,
                isHoveringPopover: $isHoveringPopover
            )
                .frame(width: 280)
        }
    }

    private var isMultiDay: Bool {
        guard let startDate = task.startDate, let endDate = task.endDate else { return false }
        return Calendar.current.startOfDay(for: startDate) != Calendar.current.startOfDay(for: endDate)
    }

    private var barColor: Color {
        if task.isCompleted {
            return Color.gray.opacity(0.30)
        }

        switch task.visualState() {
        case .notStarted:
            return theme.lavender.opacity(0.80)
        case .inProgress:
            return theme.accent.opacity(0.84)
        case .completed:
            return Color.gray.opacity(0.30)
        }
    }

    private func closePopoverAfterDelay() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) {
            guard !isHoveringPopover else { return }
            withAnimation(.easeOut(duration: 0.12)) {
                showsPopover = false
            }
        }
    }

    private func schedulePopover() {
        hoverWorkItem?.cancel()
        let workItem = DispatchWorkItem {
            withAnimation(.easeOut(duration: 0.12)) {
                showsPopover = true
            }
        }
        hoverWorkItem = workItem
        DispatchQueue.main.asyncAfter(deadline: .now() + 3.0, execute: workItem)
    }

    private func resizeGesture(edge: ResizeEdge) -> some Gesture {
        DragGesture(minimumDistance: 2)
            .onChanged { value in
                let pitch = max(1, dayWidth + daySpacing)
                let dayDelta = Int((value.translation.width / pitch).rounded())
                let calendar = Calendar.current

                switch edge {
                case .leading:
                    if resizeStartAnchor == nil {
                        resizeStartAnchor = task.startDate ?? task.endDate ?? Date()
                    }
                    guard let anchor = resizeStartAnchor,
                          let proposedStart = calendar.date(byAdding: .day, value: dayDelta, to: calendar.startOfDay(for: anchor)) else { return }
                    let currentEnd = task.endDate ?? task.startDate ?? proposedStart
                    store.updateDateRange(id: task.id, start: proposedStart, end: currentEnd)
                case .trailing:
                    if resizeEndAnchor == nil {
                        resizeEndAnchor = task.endDate ?? task.startDate ?? Date()
                    }
                    guard let anchor = resizeEndAnchor,
                          let proposedEnd = calendar.date(byAdding: .day, value: dayDelta, to: calendar.startOfDay(for: anchor)) else { return }
                    let currentStart = task.startDate ?? proposedEnd
                    store.updateDateRange(id: task.id, start: currentStart, end: proposedEnd)
                }
            }
            .onEnded { _ in
                resizeStartAnchor = nil
                resizeEndAnchor = nil
                store.save(to: localStore)
            }
    }
}

private enum ResizeEdge {
    case leading
    case trailing
}

private struct ResizeHandle: View {
    var edge: ResizeEdge
    var theme: PlanningTheme

    var body: some View {
        HStack(spacing: 1) {
            Capsule()
                .fill(Color.white.opacity(0.78))
                .frame(width: 2, height: 12)
            Capsule()
                .fill(Color.white.opacity(0.50))
                .frame(width: 2, height: 12)
        }
        .frame(width: 9, height: 18)
        .contentShape(Rectangle())
        .cursor(.resizeLeftRight)
        .help(edge == .leading ? "Drag to change start date" : "Drag to change end date")
    }
}

private struct TaskHoverPopover: View {
    var task: TodoItem
    @ObservedObject var store: TaskStore
    var localStore: LocalJSONStore
    var theme: PlanningTheme
    var language: AppLanguage
    @Binding var isPresented: Bool
    @Binding var isHoveringPopover: Bool

    private var currentTask: TodoItem {
        store.todos.first { $0.id == task.id } ?? task
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                PetBadgeView(quadrant: currentTask.quadrant, state: currentTask.visualState(), theme: theme, size: 30)

                VStack(alignment: .leading, spacing: 2) {
                    Text(currentTask.title)
                        .font(.headline)
                        .lineLimit(1)
                        .truncationMode(.tail)
                    Text(rangeLabel)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }

                Spacer()
            }

            Picker(UIString.category(language), selection: quadrantBinding) {
                ForEach(TaskQuadrant.allCases) { quadrant in
                    Text(UIString.quadrant(quadrant, language)).tag(quadrant)
                }
            }

            HStack {
                DatePicker(UIString.start(language), selection: startBinding, displayedComponents: [.date])
                DatePicker(UIString.end(language), selection: endBinding, displayedComponents: [.date])
            }
            .labelsHidden()

            Toggle(UIString.completed(language), isOn: completedBinding)

            VStack(alignment: .leading, spacing: 4) {
                Label(UIString.notes(language), systemImage: "note.text")
                    .font(.caption.weight(.semibold))
                TextEditor(text: notesBinding)
                    .scrollContentBackground(.hidden)
                    .padding(6)
                    .frame(height: 74)
                    .background(Color.white.opacity(0.70))
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            }
        }
        .padding(12)
        .background(theme.panelBackground)
        .onHover { hovering in
            isHoveringPopover = hovering
            if hovering {
                isPresented = true
            }
        }
    }

    private var quadrantBinding: Binding<TaskQuadrant> {
        Binding(
            get: { currentTask.quadrant },
            set: {
                store.updateQuadrant(id: task.id, quadrant: $0)
                store.save(to: localStore)
            }
        )
    }

    private var completedBinding: Binding<Bool> {
        Binding(
            get: { currentTask.isCompleted },
            set: {
                store.setCompleted(id: task.id, isCompleted: $0)
                store.save(to: localStore)
            }
        )
    }

    private var notesBinding: Binding<String> {
        Binding(
            get: { currentTask.notes },
            set: {
                store.updateNotes(id: task.id, notes: $0)
                store.save(to: localStore)
            }
        )
    }

    private var startBinding: Binding<Date> {
        Binding(
            get: { currentTask.startDate ?? Calendar.current.startOfDay(for: Date()) },
            set: {
                store.updateDateRange(id: task.id, start: $0, end: currentTask.endDate ?? $0)
                store.save(to: localStore)
            }
        )
    }

    private var endBinding: Binding<Date> {
        Binding(
            get: { currentTask.endDate ?? currentTask.startDate ?? Calendar.current.startOfDay(for: Date()) },
            set: {
                store.updateDateRange(id: task.id, start: currentTask.startDate ?? $0, end: $0)
                store.save(to: localStore)
            }
        )
    }

    private var rangeLabel: String {
        guard let startDate = currentTask.startDate else { return UIString.unscheduled(language) }
        let endDate = currentTask.endDate ?? startDate
        let startText = startDate.formatted(date: .abbreviated, time: .omitted)
        let endText = endDate.formatted(date: .abbreviated, time: .omitted)
        return startText == endText ? startText : "\(startText) - \(endText)"
    }
}

private struct DropHotspot: View {
    var date: Date
    var onDropTask: (String, Date) -> Void

    var body: some View {
        Color.clear
            .contentShape(Rectangle())
            .onDrop(of: [.text], isTargeted: nil) { providers in
                guard let provider = providers.first else { return false }
                provider.loadObject(ofClass: NSString.self) { object, _ in
                    guard let text = object as? String else { return }
                    DispatchQueue.main.async { onDropTask(text, date) }
                }
                return true
            }
    }
}
