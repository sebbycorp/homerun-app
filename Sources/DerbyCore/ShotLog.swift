import Foundation

public struct ShotLog: Sendable {
    public var directory: URL

    public init(directory: URL) {
        self.directory = directory
    }

    public func save(_ record: SwingRecord, clipURL: URL) throws {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let destination = directory.appendingPathComponent(record.clipFileName)
        if clipURL.standardizedFileURL != destination.standardizedFileURL {
            if FileManager.default.fileExists(atPath: destination.path) {
                try FileManager.default.removeItem(at: destination)
            }
            try FileManager.default.copyItem(at: clipURL, to: destination)
        }
        let data = try JSONEncoder().encode(record)
        try data.write(to: recordURL(for: record.id), options: .atomic)
    }

    public func load(id: UUID) throws -> SwingRecord {
        let data = try Data(contentsOf: recordURL(for: id))
        return try JSONDecoder().decode(SwingRecord.self, from: data)
    }

    public func all() throws -> [SwingRecord] {
        guard FileManager.default.fileExists(atPath: directory.path) else { return [] }
        let files = try FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil)
        let records = try files
            .filter { $0.pathExtension == "json" }
            .map { try JSONDecoder().decode(SwingRecord.self, from: Data(contentsOf: $0)) }
        return records.sorted { $0.createdAt > $1.createdAt }
    }

    public func clipURL(for record: SwingRecord) -> URL {
        directory.appendingPathComponent(record.clipFileName)
    }

    private func recordURL(for id: UUID) -> URL {
        directory.appendingPathComponent("\(id.uuidString).json")
    }
}
