import Foundation

public struct ThemePreferences: Codable, Equatable {
    public var presetID: String
    public var accentHex: String
    public var textureStrength: Double
    public var doodleDensity: Double
    public var headingStyle: String

    public init(
        presetID: String,
        accentHex: String,
        textureStrength: Double,
        doodleDensity: Double,
        headingStyle: String
    ) {
        self.presetID = presetID
        self.accentHex = accentHex
        self.textureStrength = textureStrength
        self.doodleDensity = doodleDensity
        self.headingStyle = headingStyle
    }

    public static let defaults = ThemePreferences(
        presetID: "cream-journal",
        accentHex: "#F36F6F",
        textureStrength: 0.4,
        doodleDensity: 0.5,
        headingStyle: "playful-rounded"
    )
}
