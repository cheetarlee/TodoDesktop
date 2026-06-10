import XCTest
@testable import TodoCore

final class ThemePreferencesTests: XCTestCase {
    func testThemePreferencesDefaults() {
        let theme = ThemePreferences.defaults

        XCTAssertEqual(theme.presetID, "cream-journal")
        XCTAssertEqual(theme.accentHex, "#F36F6F")
        XCTAssertEqual(theme.textureStrength, 0.4)
        XCTAssertEqual(theme.doodleDensity, 0.5)
        XCTAssertEqual(theme.headingStyle, "playful-rounded")
    }

    func testThemePreferencesCodableRoundTrip() throws {
        let theme = ThemePreferences(
            presetID: "midnight-notes",
            accentHex: "#112233",
            textureStrength: 0.8,
            doodleDensity: 0.2,
            headingStyle: "structured-serif"
        )

        let data = try JSONEncoder().encode(theme)
        let decoded = try JSONDecoder().decode(ThemePreferences.self, from: data)

        XCTAssertEqual(decoded, theme)
    }
}
