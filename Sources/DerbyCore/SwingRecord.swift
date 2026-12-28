import Foundation

public struct SwingRecord: Equatable, Sendable, Codable, Identifiable {
    public var id: UUID
    public var createdAt: Date
    public var hitterName: String
    public var cameraDistanceFeet: Double
    public var exitSpeedMph: Double
    public var launchAngleDegrees: Double
    public var estimatedCarryFeet: Double
    public var fenceFeet: Double
    public var isHomeRun: Bool
    public var clipFileName: String

    public init(
        id: UUID,
        createdAt: Date,
        hitterName: String,
        cameraDistanceFeet: Double,
        exitSpeedMph: Double,
        launchAngleDegrees: Double,
        estimatedCarryFeet: Double,
        fenceFeet: Double,
        isHomeRun: Bool,
        clipFileName: String
    ) {
        self.id = id
        self.createdAt = createdAt
        self.hitterName = hitterName
        self.cameraDistanceFeet = cameraDistanceFeet
        self.exitSpeedMph = exitSpeedMph
        self.launchAngleDegrees = launchAngleDegrees
        self.estimatedCarryFeet = estimatedCarryFeet
        self.fenceFeet = fenceFeet
        self.isHomeRun = isHomeRun
        self.clipFileName = clipFileName
    }
}
