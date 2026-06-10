import SwiftUI
import TodoCore

struct TaskDetailView: View {
    @ObservedObject var store: TaskStore
    var localStore: LocalJSONStore
    @Binding var selectedTodoID: UUID?
    var theme: PlanningTheme

    @State private var draftTitle = ""
    @State private var draftNotes = ""
    @State private var draftStartDate = Date()
    @State private var draftEndDate = Date()

    private var selectedTask: TodoItem? {
        guard let selectedTodoID else { return nil }
        return store.todos.first { $0.id == selectedTodoID }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Label("Details", systemImage: "note.text")
                    .font(.title2.weight(.semibold))
                Spacer()
                Image(systemName: "questionmark.circle")
                    .foregroundStyle(.secondary)
                    .help("Select a task to edit its title, date, completion, and notes.")
            }

            if let task = selectedTask {
                detailContent(task)
            } else {
                VStack(spacing: 12) {
                    Image(systemName: "hand.tap")
                        .font(.largeTitle)
                        .foregroundStyle(theme.lavender)
                    Text("Select a task")
                        .font(.headline)
                    Text("Its notes and date will bloom here.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .padding(16)
        .softPanel(theme.panelBackground)
        .onChange(of: selectedTodoID) { _ in
            syncDrafts()
        }
        .onAppear {
            syncDrafts()
        }
    }

    private func detailContent(_ task: TodoItem) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            TextField("Task title", text: $draftTitle)
                .textFieldStyle(.roundedBorder)
                .onSubmit(saveTitle)
                .onChange(of: draftTitle) { _ in saveTitle() }

            Toggle("Completed", isOn: Binding(
                get: { task.isCompleted },
                set: {
                    store.setCompleted(id: task.id, isCompleted: $0)
                    store.save(to: localStore)
                }
            ))
            .toggleStyle(.switch)

            DatePicker("Start", selection: $draftStartDate, displayedComponents: [.date])
                .onChange(of: draftStartDate) { newValue in
                    guard let id = selectedTodoID else { return }
                    let normalized = Calendar.current.startOfDay(for: newValue)
                    draftStartDate = normalized
                    store.updateDateRange(id: id, start: normalized, end: draftEndDate)
                    store.save(to: localStore)
                }

            DatePicker("End", selection: $draftEndDate, displayedComponents: [.date])
                .onChange(of: draftEndDate) { newValue in
                    guard let id = selectedTodoID else { return }
                    let normalized = Calendar.current.startOfDay(for: newValue)
                    draftEndDate = normalized
                    store.updateDateRange(id: id, start: draftStartDate, end: normalized)
                    store.save(to: localStore)
                }

            HStack {
                Label(rangeLabel(for: task), systemImage: "calendar")
                    .foregroundStyle(.secondary)
                    .lineLimit(1)

                Spacer()

                Button {
                    store.clearScheduledDate(id: task.id)
                    store.save(to: localStore)
                } label: {
                    Label("Clear", systemImage: "xmark.circle")
                }
                .disabled(task.startDate == nil && task.endDate == nil)
                .help("Remove this task from the calendar.")
            }

            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Label("Notes", systemImage: "pencil.and.scribble")
                        .font(.headline)
                    Spacer()
                    Text("\(draftNotes.count) chars")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                TextEditor(text: $draftNotes)
                    .scrollContentBackground(.hidden)
                    .padding(8)
                    .background(Color.white.opacity(0.72))
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .frame(minHeight: 220)
                    .onChange(of: draftNotes) { newValue in
                        store.updateNotes(id: task.id, notes: newValue)
                        store.save(to: localStore)
                }
            }

            Spacer()
        }
    }

    private func syncDrafts() {
        draftTitle = selectedTask?.title ?? ""
        draftNotes = selectedTask?.notes ?? ""
        let start = Calendar.current.startOfDay(for: selectedTask?.startDate ?? Date())
        let end = selectedTask?.endDate ?? start
        draftStartDate = Calendar.current.startOfDay(for: start)
        draftEndDate = Calendar.current.startOfDay(for: end)
    }

    private func saveTitle() {
        guard let id = selectedTodoID else { return }
        store.updateTitle(id: id, title: draftTitle)
        store.save(to: localStore)
    }

    private func rangeLabel(for task: TodoItem) -> String {
        guard let startDate = task.startDate else { return "Unscheduled" }
        let endDate = task.endDate ?? startDate
        let startText = startDate.formatted(date: .abbreviated, time: .omitted)
        let endText = endDate.formatted(date: .abbreviated, time: .omitted)
        return startText == endText ? startText : "\(startText) - \(endText)"
    }
}
