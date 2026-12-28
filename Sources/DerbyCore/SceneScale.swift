import Foundation

/// Converts pixel motion into feet. Distance-plus-FOV is the primary scale.
/// Ball diameter is a second check when the ball is found on the tee.
public struct SceneScale: Equatable, Sendable {
    /// Midpoint of the official 9 to 9¼ inch circumference.
    public static let regulationBallDiameterFeet = ((9.0 + 9.25) / 2.0) / .pi / 12.0
    public static let agreementTolerance = 0.15

    public var cameraDistanceFeet: Double
    public var horizontalFieldOfViewDegrees: Double
    public var frameWidthPixels: Double
    public var ballDiameterPixels: Double?

    public init(
        cameraDistanceFeet: Double,
        horizontalFieldOfViewDegrees: Double,
        frameWidthPixels: Double,
        ballDiameterPixels: Double?
    ) {
        self.cameraDistanceFeet = cameraDistanceFeet
        self.horizontalFieldOfViewDegrees = horizontalFieldOfViewDegrees
        self.frameWidthPixels = frameWidthPixels
        self.ballDiameterPixels = ballDiameterPixels
    }

    public var feetPerPixelFromDistance: Double {
        guard cameraDistanceFeet > 0, frameWidthPixels > 0, horizontalFieldOfViewDegrees > 0 else {
            return 0
        }
        let halfFov = (horizontalFieldOfViewDegrees / 2) * .pi / 180
        let frameWidthFeet = 2 * cameraDistanceFeet * tan(halfFov)
        return frameWidthFeet / frameWidthPixels
    }

    public var feetPerPixelFromBall: Double? {
        guard let ballDiameterPixels, ballDiameterPixels > 4 else { return nil }
        return Self.regulationBallDiameterFeet / ballDiameterPixels
    }

    public var scalesAgree: Bool {
        guard let ballScale = feetPerPixelFromBall else { return true }
        let distanceScale = feetPerPixelFromDistance
        guard distanceScale > 0 else { return false }
        let ratio = ballScale / distanceScale
        return abs(ratio - 1) <= Self.agreementTolerance
    }

    /// Prefer ball-size scale when both exist and agree. Otherwise use camera distance.
    public var feetPerPixel: Double {
        if scalesAgree, let ballScale = feetPerPixelFromBall {
            return ballScale
        }
        return feetPerPixelFromDistance
    }
}
