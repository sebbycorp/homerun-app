import XCTest
@testable import DerbyCore

final class ShotLogTests: XCTestCase {
    func testSavedSwingReloadsWithTheSameNumbers() throws {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("derby-log-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: directory) }

        let clip = FileManager.default.temporaryDirectory
            .appendingPathComponent("clip-\(UUID().uuidString).mov")
        try Data("clip".utf8).write(to: clip)
        defer { try? FileManager.default.removeItem(at: clip) }

        let record = SwingRecord(
            id: UUID(),
            createdAt: Date(timeIntervalSince1970: 1_700_000_000),
            hitterName: "Sebastian",
            cameraDistanceFeet: 10,
            exitSpeedMph: 91,
            launchAngleDegrees: 27,
            estimatedCarryFeet: 312,
            fenceFeet: 300,
            isHomeRun: true,
            clipFileName: "swing.mov"
        )
        let log = ShotLog(directory: directory)
        try log.save(record, clipURL: clip)

        let loaded = try log.load(id: record.id)
        XCTAssertEqual(loaded.exitSpeedMph, 91, accuracy: 0.01)
        XCTAssertEqual(loaded.estimatedCarryFeet, 312, accuracy: 0.01)
        XCTAssertTrue(loaded.isHomeRun)
        XCTAssertTrue(FileManager.default.fileExists(atPath: log.clipURL(for: loaded).path))
        XCTAssertEqual(try log.all().count, 1)
    }
}
