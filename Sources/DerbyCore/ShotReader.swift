import Foundation

public enum ShotReader {
    public static let feetPerSecondToMph = 0.681818

    public static func estimate(samples: [BallSample], scale: SceneScale) -> ShotEstimate {
        guard samples.count >= 3,
              scale.feetPerPixel > 0,
              scale.scalesAgree
        else {
            return .failed
        }

        guard let fit = linearFit(samples) else { return .failed }
        let vxFeet = fit.vxPixels * scale.feetPerPixel
        // Image y grows downward, so upward flight is negative pixel vy.
        let vyFeet = -fit.vyPixels * scale.feetPerPixel
        let speedFeet = hypot(vxFeet, vyFeet)
        guard speedFeet > 0 else { return .failed }

        let mph = speedFeet * feetPerSecondToMph
        let launch = atan2(vyFeet, max(abs(vxFeet), 0.0001)) * 180 / .pi
        let direction = atan2(vxFeet, max(abs(vyFeet), 0.0001)) * 180 / .pi
        return .measured(exitSpeedMph: mph, launchAngleDegrees: launch, directionDegrees: direction)
    }

    private static func linearFit(_ samples: [BallSample]) -> (vxPixels: Double, vyPixels: Double)? {
        let n = Double(samples.count)
        let sumT = samples.reduce(0) { $0 + $1.timeSeconds }
        let sumX = samples.reduce(0) { $0 + $1.xPixels }
        let sumY = samples.reduce(0) { $0 + $1.yPixels }
        let sumTT = samples.reduce(0) { $0 + $1.timeSeconds * $1.timeSeconds }
        let sumTX = samples.reduce(0) { $0 + $1.timeSeconds * $1.xPixels }
        let sumTY = samples.reduce(0) { $0 + $1.timeSeconds * $1.yPixels }
        let denom = n * sumTT - sumT * sumT
        guard abs(denom) > 1e-12 else { return nil }
        let vx = (n * sumTX - sumT * sumX) / denom
        let vy = (n * sumTY - sumT * sumY) / denom
        return (vx, vy)
    }
}
