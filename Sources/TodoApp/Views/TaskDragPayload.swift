import Foundation
import TodoCore

enum TaskDragPayload {
    case plain(UUID)
    case move(UUID, durationDays: Int)
    case start(UUID)
    case end(UUID)

    init?(rawValue: String) {
        if rawValue.hasPrefix("start:"),
           let id = UUID(uuidString: String(rawValue.dropFirst(6))) {
            self = .start(id)
            return
        }

        if rawValue.hasPrefix("end:"),
           let id = UUID(uuidString: String(rawValue.dropFirst(4))) {
            self = .end(id)
            return
        }

        if rawValue.hasPrefix("move:") {
            let parts = rawValue.split(separator: ":")
            if parts.count == 3,
               let id = UUID(uuidString: String(parts[1])),
               let duration = Int(parts[2]) {
                self = .move(id, durationDays: max(1, duration))
                return
            }
        }

        if let id = UUID(uuidString: rawValue) {
            self = .plain(id)
            return
        }

        return nil
    }

    var rawValue: String {
        switch self {
        case let .plain(id):
            return id.uuidString
        case let .move(id, durationDays):
            return "move:\(id.uuidString):\(max(1, durationDays))"
        case let .start(id):
            return "start:\(id.uuidString)"
        case let .end(id):
            return "end:\(id.uuidString)"
        }
    }
}

extension TodoItem {
    var dragPayloadString: String {
        guard let startDate, let endDate else {
            return TaskDragPayload.plain(id).rawValue
        }

        let calendar = Calendar.current
        let start = calendar.startOfDay(for: startDate)
        let end = calendar.startOfDay(for: endDate)
        let duration = (calendar.dateComponents([.day], from: start, to: end).day ?? 0) + 1
        return TaskDragPayload.move(id, durationDays: max(1, duration)).rawValue
    }
}
