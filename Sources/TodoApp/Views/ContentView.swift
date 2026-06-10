import SwiftUI
import AppKit
import TodoCore

enum CalendarMode: String, CaseIterable, Identifiable {
    case week = "Week"
    case month = "Month"

    var id: String { rawValue }

    func title(_ language: AppLanguage) -> String {
        switch self {
        case .week:
            return UIString.week(language)
        case .month:
            return UIString.month(language)
        }
    }
}

struct ContentView: View {
    @ObservedObject var store: TaskStore
    var localStore: LocalJSONStore

    @State private var selectedTodoID: UUID?
    @State private var calendarMode: CalendarMode = .week
    @State private var isTaskBoardHidden = false
    @State private var isCalendarHidden = false
    @State private var isCompactTaskListOnly = false
    @State private var isGuidePresented = false
    @AppStorage("hasSeenPlanningGuide") private var hasSeenPlanningGuide = false
    @AppStorage("selectedThemePreset") private var selectedThemePreset = ThemePreset.peachPop.rawValue
    @AppStorage("appLanguage") private var appLanguage = AppLanguage.zh.rawValue
    @State private var didResetInitialLayout = false

    init(store: TaskStore, localStore: LocalJSONStore) {
        self.store = store
        self.localStore = localStore
    }

    private var theme: PlanningTheme {
        PlanningTheme.preset(ThemePreset(rawValue: selectedThemePreset) ?? .peachPop)
    }

    private var language: AppLanguage {
        AppLanguage(rawValue: appLanguage) ?? .zh
    }

    private var isCompactFloatingTaskList: Bool {
        isCompactTaskListOnly && !isTaskBoardHidden && isCalendarHidden
    }

    var body: some View {
        VStack(spacing: 10) {
            if isTaskBoardHidden {
                CollapsedPanelButton(title: UIString.showTasks(language), systemImage: "sparkles", theme: theme) {
                    withAnimation(PlanningTheme.softAnimation) {
                        isCompactTaskListOnly = isCalendarHidden
                        isTaskBoardHidden = false
                    }
                }
            } else {
                TaskListView(
                    store: store,
                    localStore: localStore,
                    selectedTodoID: $selectedTodoID,
                    theme: theme,
                    language: language,
                    showsSetupPanel: !isCompactTaskListOnly,
                    onShowGuide: {
                        isGuidePresented = true
                    },
                    onHide: {
                        withAnimation(PlanningTheme.softAnimation) {
                            isTaskBoardHidden = true
                        }
                    }
                )
                .frame(
                    minHeight: isCompactTaskListOnly ? 220 : 190,
                    idealHeight: isCompactTaskListOnly ? 260 : 220,
                    maxHeight: isCalendarHidden ? .infinity : 260
                )
            }

            if isCalendarHidden {
                CollapsedPanelButton(title: UIString.showCalendar(language), systemImage: "calendar", theme: theme) {
                    withAnimation(PlanningTheme.softAnimation) {
                        isCompactTaskListOnly = false
                        isCalendarHidden = false
                    }
                }
            } else {
                PlanningCalendarView(
                    store: store,
                    localStore: localStore,
                    selectedTodoID: $selectedTodoID,
                    mode: $calendarMode,
                    theme: theme,
                    language: language,
                    onHide: {
                        withAnimation(PlanningTheme.softAnimation) {
                            isCalendarHidden = true
                        }
                    }
                )
                .frame(minHeight: 260, maxHeight: .infinity)
            }
        }
        .padding(10)
        .frame(
            minWidth: isCompactFloatingTaskList ? 380 : 640,
            idealWidth: isCompactFloatingTaskList ? 430 : 760,
            maxWidth: isCompactFloatingTaskList ? 520 : 920,
            minHeight: isCompactFloatingTaskList ? 300 : 480,
            idealHeight: isCompactFloatingTaskList ? 340 : 540,
            maxHeight: isCompactFloatingTaskList ? 520 : 720
        )
        .background {
            ZStack {
                theme.appBackground
            }
        }
        .toolbar {
            ToolbarItem {
                SaveStatusView(
                    lastSavedAt: store.lastSavedAt,
                    errorMessage: store.lastErrorMessage,
                    theme: theme,
                    language: language
                )
            }

            ToolbarItem {
                Picker(UIString.theme(language), selection: $selectedThemePreset) {
                    ForEach(ThemePreset.allCases) { preset in
                        Text(preset.rawValue).tag(preset.rawValue)
                    }
                }
                .pickerStyle(.menu)
                .frame(width: 128)
            }

            ToolbarItem {
                Picker(UIString.language(language), selection: $appLanguage) {
                    ForEach(AppLanguage.allCases) { language in
                        Text(language.name).tag(language.rawValue)
                    }
                }
                .pickerStyle(.segmented)
                .frame(width: 130)
            }
        }
        .sheet(isPresented: Binding(
            get: { isGuidePresented || !hasSeenPlanningGuide },
            set: {
                if !$0 {
                    isGuidePresented = false
                    hasSeenPlanningGuide = true
                }
            }
        )) {
            GuideOverlayView(isPresented: Binding(
                get: { isGuidePresented || !hasSeenPlanningGuide },
                set: {
                    if !$0 {
                        isGuidePresented = false
                        hasSeenPlanningGuide = true
                    }
                }
            ), theme: theme, language: language)
        }
        .onAppear {
            resetInitialLayoutIfNeeded()
        }
        .onChange(of: isCompactFloatingTaskList) { _ in resizeForCurrentMode() }
        .onDisappear {
            store.save(to: localStore)
        }
    }

    private func resetInitialLayoutIfNeeded() {
        guard !didResetInitialLayout else { return }
        didResetInitialLayout = true
        isTaskBoardHidden = false
        isCalendarHidden = false
        isCompactTaskListOnly = false
    }

    private func resizeForCurrentMode() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
            guard let window = NSApp.keyWindow ?? NSApp.windows.first else { return }
            let targetSize = isCompactFloatingTaskList
                ? NSSize(width: 430, height: 340)
                : NSSize(width: 760, height: 540)
            var frame = window.frame
            frame.origin.y += frame.height - targetSize.height
            frame.size = targetSize
            window.setFrame(frame, display: true, animate: true)
        }
    }
}

private struct CollapsedPanelButton: View {
    var title: String
    var systemImage: String
    var theme: PlanningTheme
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Image(systemName: systemImage)
                Text(title)
                    .font(.caption.weight(.semibold))
                    .lineLimit(1)
                    .fixedSize(horizontal: true, vertical: false)
                Spacer()
                Image(systemName: "chevron.down")
                    .font(.caption.weight(.bold))
            }
            .foregroundStyle(theme.ink)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(theme.panelBackground)
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        }
        .buttonStyle(.plain)
    }
}

private struct SaveStatusView: View {
    var lastSavedAt: Date?
    var errorMessage: String?
    var theme: PlanningTheme
    var language: AppLanguage

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: iconName)
                .foregroundStyle(statusColor)
            Text(statusText)
                .font(.caption.weight(.semibold))
                .foregroundStyle(theme.ink.opacity(errorMessage == nil ? 0.62 : 0.9))
                .lineLimit(1)
                .fixedSize(horizontal: true, vertical: false)
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 5)
        .background(statusBackground)
        .clipShape(Capsule())
        .help(helpText)
    }

    private var iconName: String {
        if errorMessage != nil { return "exclamationmark.triangle.fill" }
        if lastSavedAt != nil { return "checkmark.circle.fill" }
        return "clock"
    }

    private var statusText: String {
        if errorMessage != nil { return UIString.saveFailed(language) }
        guard let lastSavedAt else { return UIString.ready(language) }
        let time = lastSavedAt.formatted(date: .omitted, time: .shortened)
        return "\(UIString.saved(language)) \(time)"
    }

    private var helpText: String {
        errorMessage ?? (language == .zh ? "最近的更改已保存到本地。" : "Your latest changes are saved locally.")
    }

    private var statusColor: Color {
        errorMessage == nil ? theme.mint : theme.accent
    }

    private var statusBackground: Color {
        errorMessage == nil ? theme.mint.opacity(0.18) : theme.accent.opacity(0.16)
    }
}

private struct PlanningTextureLayer: View {
    var theme: PlanningTheme
    var textureStrength: Double
    var doodleDensity: Double

    var body: some View {
        GeometryReader { proxy in
            Canvas { context, size in
                let stroke = theme.accent.opacity(0.12 + (textureStrength * 0.12))
                let mintStroke = theme.mint.opacity(0.12 + (textureStrength * 0.10))
                let spacing = max(42, 90 - (doodleDensity * 42))

                var x: CGFloat = 24
                while x < size.width {
                    var path = Path()
                    path.move(to: CGPoint(x: x, y: 0))
                    path.addQuadCurve(
                        to: CGPoint(x: x + 20, y: size.height),
                        control: CGPoint(x: x + 40, y: size.height * 0.35)
                    )
                    context.stroke(path, with: .color(stroke), lineWidth: 1.2)
                    x += spacing
                }

                var y: CGFloat = 36
                while y < size.height {
                    var blob = Path()
                    blob.move(to: CGPoint(x: 20, y: y))
                    blob.addCurve(
                        to: CGPoint(x: 140, y: y + 6),
                        control1: CGPoint(x: 54, y: y - 18),
                        control2: CGPoint(x: 92, y: y + 22)
                    )
                    context.stroke(blob, with: .color(mintStroke), lineWidth: 1.4)
                    y += spacing * 0.9
                }
            }
            .overlay(alignment: .topTrailing) {
                DoodleSticker(theme: theme)
                    .padding(26)
            }
            .overlay(alignment: .bottomLeading) {
                DoodleSticker(theme: theme, mirrored: true)
                    .padding(28)
            }
        }
        .ignoresSafeArea()
    }
}

private struct DoodleSticker: View {
    var theme: PlanningTheme
    var mirrored = false

    var body: some View {
        ZStack {
            Circle()
                .fill(theme.butter.opacity(0.20))
                .frame(width: 88, height: 88)
            Image(systemName: "sparkles")
                .font(.system(size: 30, weight: .semibold))
                .foregroundStyle(theme.accent.opacity(0.45))
            Image(systemName: "scribble.variable")
                .font(.system(size: 42, weight: .regular))
                .foregroundStyle(theme.lavender.opacity(0.36))
                .rotationEffect(.degrees(mirrored ? -18 : 18))
                .offset(x: mirrored ? -8 : 8, y: mirrored ? 10 : -10)
        }
        .rotationEffect(.degrees(mirrored ? -8 : 8))
    }
}
