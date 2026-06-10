import SwiftUI

enum ThemePreset: String, CaseIterable, Identifiable {
    case peachPop = "Peach Pop"
    case mintStudio = "Mint Studio"
    case twilightCandy = "Twilight Candy"

    var id: String { rawValue }
}

struct PlanningTheme {
    var appBackground: Color
    var panelBackground: Color
    var accent: Color
    var mint: Color
    var butter: Color
    var lavender: Color
    var ink: Color

    static let softAnimation = Animation.spring(response: 0.28, dampingFraction: 0.84)

    static func preset(_ preset: ThemePreset) -> PlanningTheme {
        switch preset {
        case .peachPop:
            return PlanningTheme(
                appBackground: Color(red: 1.0, green: 0.97, blue: 0.93),
                panelBackground: Color(red: 1.0, green: 0.99, blue: 0.96),
                accent: Color(red: 0.95, green: 0.45, blue: 0.53),
                mint: Color(red: 0.62, green: 0.86, blue: 0.76),
                butter: Color(red: 1.0, green: 0.85, blue: 0.45),
                lavender: Color(red: 0.74, green: 0.68, blue: 0.92),
                ink: Color(red: 0.25, green: 0.21, blue: 0.28)
            )
        case .mintStudio:
            return PlanningTheme(
                appBackground: Color(red: 0.93, green: 0.98, blue: 0.95),
                panelBackground: Color(red: 0.98, green: 1.0, blue: 0.99),
                accent: Color(red: 0.17, green: 0.62, blue: 0.52),
                mint: Color(red: 0.56, green: 0.84, blue: 0.75),
                butter: Color(red: 0.99, green: 0.87, blue: 0.56),
                lavender: Color(red: 0.55, green: 0.79, blue: 0.81),
                ink: Color(red: 0.16, green: 0.30, blue: 0.28)
            )
        case .twilightCandy:
            return PlanningTheme(
                appBackground: Color(red: 0.95, green: 0.94, blue: 1.0),
                panelBackground: Color(red: 0.99, green: 0.98, blue: 1.0),
                accent: Color(red: 0.57, green: 0.38, blue: 0.95),
                mint: Color(red: 0.56, green: 0.84, blue: 0.78),
                butter: Color(red: 1.0, green: 0.82, blue: 0.55),
                lavender: Color(red: 0.84, green: 0.66, blue: 0.98),
                ink: Color(red: 0.22, green: 0.18, blue: 0.34)
            )
        }
    }
}

struct SoftPanel: ViewModifier {
    var panelColor: Color

    func body(content: Content) -> some View {
        content
            .background(panelColor)
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            .shadow(color: .black.opacity(0.05), radius: 8, x: 0, y: 3)
    }
}

extension View {
    func softPanel(_ panelColor: Color) -> some View {
        modifier(SoftPanel(panelColor: panelColor))
    }
}
