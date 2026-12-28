public struct SwingInput: Equatable, Sendable {
    public var exitSpeedMph: Double
    public var launchAngleDegrees: Double

    public init(exitSpeedMph: Double, launchAngleDegrees: Double) {
        self.exitSpeedMph = exitSpeedMph
        self.launchAngleDegrees = launchAngleDegrees
    }
}

public struct FlightResult: Equatable, Sendable {
    public var carryFeet: Double
    public var hangTimeSeconds: Double
    public var apexFeet: Double

    public init(carryFeet: Double, hangTimeSeconds: Double, apexFeet: Double) {
        self.carryFeet = carryFeet
        self.hangTimeSeconds = hangTimeSeconds
        self.apexFeet = apexFeet
    }

    public func isHomeRun(fenceFeet: Double) -> Bool {
        carryFeet >= fenceFeet
    }
}
