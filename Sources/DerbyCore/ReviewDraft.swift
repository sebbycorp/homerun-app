public struct ReviewDraft: Equatable, Sendable {
    public var cameraDistanceFeet: Double
    public var exitSpeedMph: Double?
    public var launchAngleDegrees: Double?
    public var directionDegrees: Double
    public var estimateFailed: Bool
    public var clipFileName: String?

    public static let minimumSpeedMph = 20.0
    public static let maximumSpeedMph = 120.0
    public static let minimumLaunchDegrees = -15.0
    public static let maximumLaunchDegrees = 70.0

    public init(estimate: ShotEstimate, cameraDistanceFeet: Double, clipFileName: String? = nil) {
        self.cameraDistanceFeet = cameraDistanceFeet
        self.clipFileName = clipFileName
        self.directionDegrees = 0
        switch estimate {
        case let .measured(speed, launch, direction):
            self.exitSpeedMph = speed
            self.launchAngleDegrees = launch
            self.directionDegrees = direction
            self.estimateFailed = false
        case .failed:
            self.exitSpeedMph = nil
            self.launchAngleDegrees = nil
            self.estimateFailed = true
        }
    }

    public var isOutsideNormalSwing: Bool {
        guard let exitSpeedMph, let launchAngleDegrees else { return true }
        return exitSpeedMph < Self.minimumSpeedMph
            || exitSpeedMph > Self.maximumSpeedMph
            || launchAngleDegrees < Self.minimumLaunchDegrees
            || launchAngleDegrees > Self.maximumLaunchDegrees
    }

    public var needsConfirm: Bool {
        estimateFailed || isOutsideNormalSwing
    }

    public var canConfirm: Bool {
        exitSpeedMph != nil && launchAngleDegrees != nil
    }

    public func confirmedInput() -> SwingInput {
        SwingInput(
            exitSpeedMph: exitSpeedMph ?? 0,
            launchAngleDegrees: launchAngleDegrees ?? 0
        )
    }
}
