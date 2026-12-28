public struct BallSample: Equatable, Sendable {
    public var timeSeconds: Double
    public var xPixels: Double
    public var yPixels: Double

    public init(timeSeconds: Double, xPixels: Double, yPixels: Double) {
        self.timeSeconds = timeSeconds
        self.xPixels = xPixels
        self.yPixels = yPixels
    }
}

public enum ShotEstimate: Equatable, Sendable {
    case measured(exitSpeedMph: Double, launchAngleDegrees: Double, directionDegrees: Double)
    case failed
}
