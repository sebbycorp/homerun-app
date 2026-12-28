import XCTest
@testable import DerbyCore

final class ShotReaderTests: XCTestCase {
    /// Side-on path: ball moves right and up. Image y grows downward.
    func testKnownSideOnPathProducesSpeedAndLaunch() {
        let scale = SceneScale(
            cameraDistanceFeet: 10,
            horizontalFieldOfViewDegrees: 70,
            frameWidthPixels: 1920,
            ballDiameterPixels: nil
        )
        // 90 mph at 30 degrees, sampled at 240 fps for 5 frames after contact.
        let samples = Self.flightSamples(
            speedMph: 90,
            launchDegrees: 30,
            feetPerPixel: scale.feetPerPixel,
            frameRate: 240,
            count: 6
        )
        let estimate = ShotReader.estimate(samples: samples, scale: scale)
        guard case let .measured(speed, launch, _) = estimate else {
            return XCTFail("Expected a measured swing")
        }
        XCTAssertEqual(speed, 90, accuracy: 2)
        XCTAssertEqual(launch, 30, accuracy: 2)
    }

    func testBallDiameterScaleOverridesDistanceWhenBothAgree() {
        let distanceScale = SceneScale(
            cameraDistanceFeet: 10,
            horizontalFieldOfViewDegrees: 70,
            frameWidthPixels: 1920,
            ballDiameterPixels: nil
        )
        let ballPixels = SceneScale.regulationBallDiameterFeet / distanceScale.feetPerPixelFromDistance
        let both = SceneScale(
            cameraDistanceFeet: 10,
            horizontalFieldOfViewDegrees: 70,
            frameWidthPixels: 1920,
            ballDiameterPixels: ballPixels
        )
        XCTAssertTrue(both.scalesAgree)
        XCTAssertEqual(both.feetPerPixel, distanceScale.feetPerPixelFromDistance, accuracy: 0.0001)
    }

    func testDisagreeingScalesFailTheEstimate() {
        let scale = SceneScale(
            cameraDistanceFeet: 10,
            horizontalFieldOfViewDegrees: 70,
            frameWidthPixels: 1920,
            ballDiameterPixels: 8
        )
        XCTAssertFalse(scale.scalesAgree)
        let samples = [
            BallSample(timeSeconds: 0.00, xPixels: 400, yPixels: 700),
            BallSample(timeSeconds: 0.01, xPixels: 520, yPixels: 640),
            BallSample(timeSeconds: 0.02, xPixels: 640, yPixels: 580)
        ]
        XCTAssertEqual(ShotReader.estimate(samples: samples, scale: scale), .failed)
    }

    func testEmptySamplesFail() {
        let scale = SceneScale(
            cameraDistanceFeet: 10,
            horizontalFieldOfViewDegrees: 70,
            frameWidthPixels: 1920,
            ballDiameterPixels: nil
        )
        XCTAssertEqual(ShotReader.estimate(samples: [], scale: scale), .failed)
    }

    func testTwoSamplesFail() {
        let scale = SceneScale(
            cameraDistanceFeet: 10,
            horizontalFieldOfViewDegrees: 70,
            frameWidthPixels: 1920,
            ballDiameterPixels: nil
        )
        let samples = [
            BallSample(timeSeconds: 0, xPixels: 100, yPixels: 100),
            BallSample(timeSeconds: 0.01, xPixels: 140, yPixels: 90)
        ]
        XCTAssertEqual(ShotReader.estimate(samples: samples, scale: scale), .failed)
    }

    func testGroundBallReportsNegativeLaunch() {
        let scale = SceneScale(
            cameraDistanceFeet: 10,
            horizontalFieldOfViewDegrees: 70,
            frameWidthPixels: 1920,
            ballDiameterPixels: nil
        )
        let samples = Self.flightSamples(
            speedMph: 70,
            launchDegrees: -8,
            feetPerPixel: scale.feetPerPixel,
            frameRate: 240,
            count: 5
        )
        guard case let .measured(_, launch, _) = ShotReader.estimate(samples: samples, scale: scale) else {
            return XCTFail("Expected a measured swing")
        }
        XCTAssertEqual(launch, -8, accuracy: 2)
    }

    private static func flightSamples(
        speedMph: Double,
        launchDegrees: Double,
        feetPerPixel: Double,
        frameRate: Double,
        count: Int
    ) -> [BallSample] {
        let feetPerSecond = speedMph / 0.681818
        let launch = launchDegrees * .pi / 180
        let vx = feetPerSecond * cos(launch)
        let vy = feetPerSecond * sin(launch)
        let originX = 500.0
        let originY = 800.0
        return (0..<count).map { index in
            let t = Double(index) / frameRate
            let xFeet = vx * t
            let yFeet = vy * t
            return BallSample(
                timeSeconds: t,
                xPixels: originX + xFeet / feetPerPixel,
                yPixels: originY - yFeet / feetPerPixel
            )
        }
    }
}
