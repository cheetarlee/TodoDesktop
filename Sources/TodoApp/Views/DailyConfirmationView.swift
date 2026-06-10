import SwiftUI
import TodoCore

struct DailyConfirmationView: View {
    @ObservedObject var store: TaskStore
    @Binding var isPresented: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Today")
                .font(.largeTitle)

            if store.todayTasks.isEmpty {
                Text("No tasks planned for today.")
                    .foregroundStyle(.secondary)
            } else {
                ForEach(store.todayTasks) { task in
                    HStack {
                        Image(systemName: "circle")
                            .foregroundStyle(.secondary)
                        Text(task.title)
                    }
                }
            }

            HStack {
                Spacer()
                Button("Continue") {
                    isPresented = false
                }
                .keyboardShortcut(.defaultAction)
            }
        }
        .padding(24)
        .frame(width: 460)
    }
}
