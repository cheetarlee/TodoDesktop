import SwiftUI
import TodoCore

enum TaskVisualState {
    case notStarted
    case inProgress
    case completed
}

struct PetBadgeView: View {
    var quadrant: TaskQuadrant
    var state: TaskVisualState
    var theme: PlanningTheme
    var size: CGFloat
    @State private var isAnimating = false

    var body: some View {
        ZStack {
            Circle()
                .fill(backgroundColor)

            Text(petGlyph)
                .font(.system(size: size * 0.58, weight: .semibold))
                .offset(y: glyphYOffset)
                .offset(x: state == .inProgress && isAnimating ? size * 0.08 : 0)
                .rotationEffect(.degrees(glyphRotation + (state == .inProgress && isAnimating ? 8 : 0)))
                .scaleEffect(state == .inProgress && isAnimating ? 1.08 : 1)
                .saturation(state == .completed ? 0 : 1)
                .opacity(state == .completed ? 0.56 : 1)

            if state == .inProgress {
                MotionMarks(theme: theme, size: size)
                    .offset(x: size * 0.36, y: -size * 0.24)
            }

            if state == .completed {
                Image(systemName: "moon.zzz.fill")
                    .font(.system(size: size * 0.23, weight: .bold))
                    .foregroundStyle(.gray.opacity(0.78))
                    .offset(x: size * 0.22, y: -size * 0.28)
            }
        }
        .frame(width: size, height: size)
        .accessibilityLabel("\(quadrant.label), \(stateLabel)")
        .help("\(quadrant.label) - \(stateLabel)")
        .onAppear {
            guard state == .inProgress else { return }
            withAnimation(.easeInOut(duration: 0.55).repeatForever(autoreverses: true)) {
                isAnimating = true
            }
        }
        .onChange(of: state) { newState in
            isAnimating = false
            guard newState == .inProgress else { return }
            withAnimation(.easeInOut(duration: 0.55).repeatForever(autoreverses: true)) {
                isAnimating = true
            }
        }
    }

    private var petGlyph: String {
        switch quadrant {
        case .importantUrgent:
            return "🦁"
        case .important:
            return "🦉"
        case .urgent:
            return "🐶"
        case .later:
            return "🐰"
        }
    }

    private var backgroundColor: Color {
        if state == .completed {
            return Color.gray.opacity(0.20)
        }

        switch quadrant {
        case .importantUrgent:
            return theme.accent.opacity(0.22)
        case .important:
            return theme.lavender.opacity(0.24)
        case .urgent:
            return theme.butter.opacity(0.30)
        case .later:
            return theme.mint.opacity(0.24)
        }
    }

    private var glyphYOffset: CGFloat {
        switch state {
        case .notStarted:
            return size * 0.05
        case .inProgress:
            return -size * 0.02
        case .completed:
            return size * 0.03
        }
    }

    private var glyphRotation: Double {
        switch state {
        case .notStarted:
            return -8
        case .inProgress:
            return 5
        case .completed:
            return 0
        }
    }

    private var stateLabel: String {
        switch state {
        case .notStarted:
            return "Not started"
        case .inProgress:
            return "In progress"
        case .completed:
            return "Completed"
        }
    }
}

private struct MotionMarks: View {
    var theme: PlanningTheme
    var size: CGFloat

    var body: some View {
        VStack(spacing: size * 0.07) {
            Capsule()
                .fill(theme.accent.opacity(0.62))
                .frame(width: size * 0.22, height: 2)
            Capsule()
                .fill(theme.accent.opacity(0.42))
                .frame(width: size * 0.15, height: 2)
        }
    }
}

extension TodoItem {
    func visualState(now: Date = Date(), calendar: Calendar = .current) -> TaskVisualState {
        if isCompleted {
            return .completed
        }

        guard let startDate else {
            return .notStarted
        }

        let today = calendar.startOfDay(for: now)
        let start = calendar.startOfDay(for: startDate)
        let end = calendar.startOfDay(for: endDate ?? startDate)

        if today < start {
            return .notStarted
        }

        if today <= end {
            return .inProgress
        }

        return .inProgress
    }
}
