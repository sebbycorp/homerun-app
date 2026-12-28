import XCTest
@testable import DerbyCore

final class DerbyGameTests: XCTestCase {
    func testRejectsZeroOrFiveHitters() {
        XCTAssertThrowsError(try DerbyGame(hitterNames: [], fenceFeet: 300))
        XCTAssertThrowsError(try DerbyGame(hitterNames: ["A", "B", "C", "D", "E"], fenceFeet: 300))
    }

    func testTenSwingsEndATurnUnlessTheLastIsAHomer() throws {
        var game = try DerbyGame(hitterNames: ["Sebastian"], fenceFeet: 300)
        for _ in 0..<9 {
            game.record(swing: measured(carry: 220, fence: 300))
        }
        XCTAssertFalse(game.currentTurnComplete)
        game.record(swing: measured(carry: 220, fence: 300))
        XCTAssertTrue(game.currentTurnComplete)
        XCTAssertEqual(game.standings[0].homeRuns, 0)
    }

    func testHomerOnLastSwingKeepsTheTurnOpen() throws {
        var game = try DerbyGame(hitterNames: ["Sebastian"], fenceFeet: 300)
        for _ in 0..<9 {
            game.record(swing: measured(carry: 200, fence: 300))
        }
        game.record(swing: measured(carry: 340, fence: 300))
        XCTAssertFalse(game.currentTurnComplete)
        XCTAssertEqual(game.standings[0].homeRuns, 1)
        game.record(swing: measured(carry: 180, fence: 300))
        XCTAssertTrue(game.currentTurnComplete)
    }

    func testFailedTrackCountsAsASwingWithNoDistance() throws {
        var game = try DerbyGame(hitterNames: ["Sebastian"], fenceFeet: 300)
        game.record(swing: .failedTrack)
        XCTAssertEqual(game.standings[0].swingsTaken, 1)
        XCTAssertEqual(game.standings[0].totalFeet, 0, accuracy: 0.01)
        XCTAssertEqual(game.standings[0].homeRuns, 0)
    }

    func testCameraMissCanBeRetakenOnceWithoutCounting() throws {
        var game = try DerbyGame(hitterNames: ["Sebastian"], fenceFeet: 300)
        game.record(swing: .failedTrack)
        XCTAssertTrue(game.canRetakeFailedTrack)
        game.retakeFailedTrack()
        XCTAssertEqual(game.standings[0].swingsTaken, 0)
        XCTAssertFalse(game.canRetakeFailedTrack)
        game.record(swing: measured(carry: 310, fence: 300))
        XCTAssertEqual(game.standings[0].swingsTaken, 1)
        XCTAssertEqual(game.standings[0].homeRuns, 1)
    }

    func testWinnerIsMostHomeRunsThenTotalFeet() throws {
        var game = try DerbyGame(hitterNames: ["Ada", "Bea"], fenceFeet: 300)
        for _ in 0..<10 {
            game.record(swing: measured(carry: 320, fence: 300))
        }
        // A home run on the last allotted swing keeps the turn open.
        game.record(swing: measured(carry: 180, fence: 300))
        XCTAssertTrue(game.currentTurnComplete)
        game.advanceToNextHitter()
        for _ in 0..<10 {
            game.record(swing: measured(carry: 200, fence: 300))
        }
        XCTAssertTrue(game.currentTurnComplete)
        game.advanceToNextHitter()
        XCTAssertTrue(game.sessionComplete)
        XCTAssertEqual(game.leader?.name, "Ada")
        XCTAssertEqual(game.standings[0].homeRuns, 10)
    }

    func testFenceChoiceChangesHomeRunCalls() throws {
        var shortFence = try DerbyGame(hitterNames: ["Ada"], fenceFeet: 250)
        shortFence.record(swing: measured(carry: 270, fence: 250))
        XCTAssertEqual(shortFence.standings[0].homeRuns, 1)

        var deepFence = try DerbyGame(hitterNames: ["Ada"], fenceFeet: 350)
        deepFence.record(swing: measured(carry: 270, fence: 350))
        XCTAssertEqual(deepFence.standings[0].homeRuns, 0)
    }

    private func measured(carry: Double, fence: Double) -> PostedSwing {
        .measured(
            exitSpeedMph: 90,
            launchAngleDegrees: 28,
            estimatedCarryFeet: carry,
            isHomeRun: carry >= fence
        )
    }
}
