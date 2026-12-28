import XCTest
@testable import DerbyCore

final class ReviewDraftTests: XCTestCase {
    func testCleanSwingCanAutoPost() {
        let draft = ReviewDraft(
            estimate: .measured(exitSpeedMph: 88, launchAngleDegrees: 26, directionDegrees: 2),
            cameraDistanceFeet: 10
        )
        XCTAssertFalse(draft.needsConfirm)
        XCTAssertTrue(draft.canConfirm)
        XCTAssertEqual(draft.confirmedInput().exitSpeedMph, 88, accuracy: 0.01)
    }

    func testFailedTrackNeedsConfirm() {
        let draft = ReviewDraft(estimate: .failed, cameraDistanceFeet: 10)
        XCTAssertTrue(draft.needsConfirm)
        XCTAssertTrue(draft.estimateFailed)
        XCTAssertFalse(draft.canConfirm)
    }

    func testWildSpeedNeedsConfirm() {
        let draft = ReviewDraft(
            estimate: .measured(exitSpeedMph: 180, launchAngleDegrees: 25, directionDegrees: 0),
            cameraDistanceFeet: 10
        )
        XCTAssertTrue(draft.isOutsideNormalSwing)
        XCTAssertTrue(draft.needsConfirm)
    }

    func testEditedValuesAreWhatTheFlightUses() {
        var draft = ReviewDraft(estimate: .failed, cameraDistanceFeet: 10)
        draft.exitSpeedMph = 92
        draft.launchAngleDegrees = 31
        XCTAssertTrue(draft.canConfirm)
        let input = draft.confirmedInput()
        XCTAssertEqual(input.exitSpeedMph, 92, accuracy: 0.01)
        XCTAssertEqual(input.launchAngleDegrees, 31, accuracy: 0.01)
    }
}
