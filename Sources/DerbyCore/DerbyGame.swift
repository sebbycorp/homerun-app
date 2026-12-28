import Foundation

public enum PostedSwing: Equatable, Sendable {
    case measured(exitSpeedMph: Double, launchAngleDegrees: Double, estimatedCarryFeet: Double, isHomeRun: Bool)
    case failedTrack
}

public struct HitterStanding: Equatable, Sendable, Identifiable {
    public var id: String { name }
    public var name: String
    public var homeRuns: Int
    public var totalFeet: Double
    public var longestFeet: Double
    public var swingsTaken: Int
    public var smashPoints: Int

    public init(
        name: String,
        homeRuns: Int = 0,
        totalFeet: Double = 0,
        longestFeet: Double = 0,
        swingsTaken: Int = 0,
        smashPoints: Int = 0
    ) {
        self.name = name
        self.homeRuns = homeRuns
        self.totalFeet = totalFeet
        self.longestFeet = longestFeet
        self.swingsTaken = swingsTaken
        self.smashPoints = smashPoints
    }
}

public enum DerbyGameError: Error, Equatable {
    case hitterCount
}

public struct DerbyGame: Equatable, Sendable {
    public static let swingsPerTurn = 10
    public static let allowedFences: [Double] = [250, 300, 350]

    public private(set) var fenceFeet: Double
    public private(set) var standings: [HitterStanding]
    public private(set) var currentHitterIndex: Int
    public private(set) var lastSwing: PostedSwing?
    public private(set) var canRetakeFailedTrack: Bool
    public private(set) var sessionComplete: Bool

    public init(hitterNames: [String], fenceFeet: Double) throws {
        let names = hitterNames
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        guard (1...4).contains(names.count) else { throw DerbyGameError.hitterCount }
        self.fenceFeet = fenceFeet
        self.standings = names.map { HitterStanding(name: $0) }
        self.currentHitterIndex = 0
        self.lastSwing = nil
        self.canRetakeFailedTrack = true
        self.sessionComplete = false
    }

    public var currentHitter: HitterStanding {
        standings[currentHitterIndex]
    }

    public var swingsRemainingInAllotment: Int {
        max(Self.swingsPerTurn - currentHitter.swingsTaken, 0)
    }

    public var currentTurnComplete: Bool {
        guard currentHitter.swingsTaken >= Self.swingsPerTurn else { return false }
        if case let .measured(_, _, _, isHomeRun) = lastSwing, isHomeRun {
            return false
        }
        return true
    }

    public var leader: HitterStanding? {
        rankedStandings.first
    }

    public var lastSmash: SmashResult? {
        guard case let .measured(_, _, carry, _) = lastSwing else { return nil }
        return SmashBoard.smash(carryFeet: carry)
    }

    public var rankedStandings: [HitterStanding] {
        standings.sorted { lhs, rhs in
            if lhs.smashPoints != rhs.smashPoints { return lhs.smashPoints > rhs.smashPoints }
            if lhs.homeRuns != rhs.homeRuns { return lhs.homeRuns > rhs.homeRuns }
            if lhs.totalFeet != rhs.totalFeet { return lhs.totalFeet > rhs.totalFeet }
            return lhs.longestFeet > rhs.longestFeet
        }
    }

    public mutating func record(swing: PostedSwing) {
        guard !sessionComplete, !currentTurnComplete else { return }
        lastSwing = swing
        var hitter = standings[currentHitterIndex]
        hitter.swingsTaken += 1
        if case let .measured(_, _, carry, isHomeRun) = swing {
            hitter.totalFeet += max(carry, 0)
            hitter.longestFeet = max(hitter.longestFeet, carry)
            if isHomeRun { hitter.homeRuns += 1 }
            hitter.smashPoints += SmashBoard.smash(carryFeet: carry).points
        }
        standings[currentHitterIndex] = hitter
        canRetakeFailedTrack = true
    }

    public mutating func retakeFailedTrack() {
        guard canRetakeFailedTrack, case .failedTrack = lastSwing else { return }
        var hitter = standings[currentHitterIndex]
        hitter.swingsTaken = max(hitter.swingsTaken - 1, 0)
        standings[currentHitterIndex] = hitter
        lastSwing = nil
        canRetakeFailedTrack = false
    }

    public mutating func advanceToNextHitter() {
        guard currentTurnComplete else { return }
        if currentHitterIndex + 1 < standings.count {
            currentHitterIndex += 1
            lastSwing = nil
            canRetakeFailedTrack = true
        } else {
            sessionComplete = true
        }
    }
}
