import XCTest
@testable import DerbyCore

final class FlightModelTests: XCTestCase {
    func testSameInputGivesTheSameCarry() {
        let input = SwingInput(exitSpeedMph: 95, launchAngleDegrees: 28)
        let first = FlightModel.fly(input)
        let second = FlightModel.fly(input)
        XCTAssertEqual(first.carryFeet, second.carryFeet, accuracy: 0.001)
        XCTAssertEqual(first.hangTimeSeconds, second.hangTimeSeconds, accuracy: 0.001)
    }

    func testFasterBallCarriesFarther() {
        let slow = FlightModel.fly(SwingInput(exitSpeedMph: 75, launchAngleDegrees: 28))
        let fast = FlightModel.fly(SwingInput(exitSpeedMph: 100, launchAngleDegrees: 28))
        XCTAssertGreaterThan(fast.carryFeet, slow.carryFeet)
    }

    func testFlyBallCarriesFartherThanAGrounder() {
        let grounder = FlightModel.fly(SwingInput(exitSpeedMph: 90, launchAngleDegrees: -5))
        let fly = FlightModel.fly(SwingInput(exitSpeedMph: 90, launchAngleDegrees: 28))
        XCTAssertGreaterThan(fly.carryFeet, grounder.carryFeet)
        XCTAssertLessThan(grounder.carryFeet, 120)
    }

    func testTypicalHardFlyClearsAShortFenceBand() {
        // Model check only. Not a measured carry from this app.
        let result = FlightModel.fly(SwingInput(exitSpeedMph: 100, launchAngleDegrees: 28))
        XCTAssertGreaterThan(result.carryFeet, 280)
        XCTAssertLessThan(result.carryFeet, 480)
    }

    func testHomeRunUsesFenceDistance() {
        let result = FlightModel.fly(SwingInput(exitSpeedMph: 100, launchAngleDegrees: 28))
        XCTAssertTrue(result.isHomeRun(fenceFeet: 250))
        XCTAssertEqual(result.isHomeRun(fenceFeet: 600), false)
    }

    func testAssumedBackspinIsDocumented() {
        XCTAssertEqual(FlightModel.assumedBackspinRpm, 2000, accuracy: 0.1)
    }
}
