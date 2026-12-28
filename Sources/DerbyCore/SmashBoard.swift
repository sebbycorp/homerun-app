import Foundation

public struct SmashTarget: Equatable, Sendable, Identifiable {
    public var id: String
    public var name: String
    public var distanceFeet: Double
    public var points: Int

    public init(id: String, name: String, distanceFeet: Double, points: Int) {
        self.id = id
        self.name = name
        self.distanceFeet = distanceFeet
        self.points = points
    }
}

public struct SmashResult: Equatable, Sendable {
    public var carryFeet: Double
    public var broken: [SmashTarget]
    public var standing: [SmashTarget]
    public var points: Int

    public init(carryFeet: Double, broken: [SmashTarget], standing: [SmashTarget], points: Int) {
        self.carryFeet = carryFeet
        self.broken = broken
        self.standing = standing
        self.points = points
    }

    public var smashedAnything: Bool { !broken.isEmpty }

    public var clearedField: Bool { standing.isEmpty && smashedAnything }
}

/// Cartoon smashables sit at increasing distances. A hit breaks every target
/// its estimated carry reaches. Farther targets are worth more, so a longer
/// ball breaks more and scores more. Each swing resets the field.
public enum SmashBoard {
    public static let targets: [SmashTarget] = [
        SmashTarget(id: "cooler", name: "Cooler", distanceFeet: 120, points: 25),
        SmashTarget(id: "picnic", name: "Picnic table", distanceFeet: 180, points: 50),
        SmashTarget(id: "dugout", name: "Dugout", distanceFeet: 240, points: 80),
        SmashTarget(id: "banner", name: "Fence banner", distanceFeet: 300, points: 120),
        SmashTarget(id: "scoreboard", name: "Scoreboard", distanceFeet: 360, points: 180),
        SmashTarget(id: "bleachers", name: "Bleachers", distanceFeet: 420, points: 250),
        SmashTarget(id: "jumbotron", name: "Jumbotron", distanceFeet: 480, points: 350)
    ]

    public static func smash(carryFeet: Double) -> SmashResult {
        let carry = max(carryFeet, 0)
        let broken = targets.filter { carry >= $0.distanceFeet }
        let standing = targets.filter { carry < $0.distanceFeet }
        return SmashResult(
            carryFeet: carry,
            broken: broken,
            standing: standing,
            points: broken.reduce(0) { $0 + $1.points }
        )
    }
}
