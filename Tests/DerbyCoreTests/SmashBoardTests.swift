import XCTest
@testable import DerbyCore

final class SmashBoardTests: XCTestCase {
    func testTargetsSitAtIncreasingDistancesWithRisingPoints() {
        let targets = SmashBoard.targets
        XCTAssertGreaterThanOrEqual(targets.count, 5)
        for index in 1..<targets.count {
            XCTAssertGreaterThan(targets[index].distanceFeet, targets[index - 1].distanceFeet)
            XCTAssertGreaterThan(targets[index].points, targets[index - 1].points)
        }
    }

    func testShortCarryBreaksNothing() {
        let result = SmashBoard.smash(carryFeet: 90)
        XCTAssertTrue(result.broken.isEmpty)
        XCTAssertEqual(result.standing.count, SmashBoard.targets.count)
        XCTAssertEqual(result.points, 0)
        XCTAssertFalse(result.smashedAnything)
    }

    func testCarryBreaksEveryTargetItReaches() {
        let result = SmashBoard.smash(carryFeet: 240)
        XCTAssertEqual(result.broken.map(\.id), ["cooler", "picnic", "dugout"])
        XCTAssertEqual(result.standing.map(\.id), ["banner", "scoreboard", "bleachers", "jumbotron"])
        XCTAssertEqual(result.points, 25 + 50 + 80)
    }

    func testExactTargetDistanceBreaksThatTarget() {
        let result = SmashBoard.smash(carryFeet: 300)
        XCTAssertTrue(result.broken.contains(where: { $0.id == "banner" }))
        XCTAssertFalse(result.standing.contains(where: { $0.id == "banner" }))
    }

    func testFartherHitBreaksMoreAndScoresMore() {
        let shorter = SmashBoard.smash(carryFeet: 200)
        let farther = SmashBoard.smash(carryFeet: 406)
        XCTAssertGreaterThan(farther.broken.count, shorter.broken.count)
        XCTAssertGreaterThan(farther.points, shorter.points)
        XCTAssertTrue(Set(shorter.broken.map(\.id)).isSubset(of: Set(farther.broken.map(\.id))))
    }

    func testMonsterShotClearsTheField() {
        let result = SmashBoard.smash(carryFeet: 500)
        XCTAssertTrue(result.clearedField)
        XCTAssertEqual(result.points, SmashBoard.targets.reduce(0) { $0 + $1.points })
    }
}
