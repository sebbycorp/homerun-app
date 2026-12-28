import Foundation

/// Baseball flight with drag and Magnus lift. Spin is assumed: the phone does not measure it.
/// Drag and lift coefficients follow Alan Nathan's 2017 Statcast fit.
public enum FlightModel {
    public static let assumedBackspinRpm = 2000.0
    public static let teeHeightFeet = 3.0

    public static func fly(_ input: SwingInput) -> FlightResult {
        let speed = max(input.exitSpeedMph, 0) * 0.44704
        let launch = input.launchAngleDegrees * .pi / 180
        var vx = speed * cos(launch)
        var vy = speed * sin(launch)
        var x = 0.0
        var y = teeHeightFeet * 0.3048
        var apex = y

        let dt = 0.005
        let mass = 0.145
        let radius = 0.0369
        let area = Double.pi * radius * radius
        let rho = 1.225
        let omega = assumedBackspinRpm * 2 * Double.pi / 60
        let g = 9.80665
        let k = 0.5 * rho * area / mass

        var time = 0.0
        var steps = 0
        while steps < 20_000 {
            steps += 1
            let v = max(hypot(vx, vy), 0.001)
            let spinFactor = radius * omega / v
            let cd = 0.297 + 0.0292 * (assumedBackspinRpm / 1000)
            let cl = (1.120 * spinFactor) / (0.583 + 2.333 * spinFactor)
            let ax = -k * cd * v * vx + k * cl * v * (-vy)
            let ay = -g - k * cd * v * vy + k * cl * v * vx

            let previousY = y
            vx += ax * dt
            vy += ay * dt
            x += vx * dt
            y += vy * dt
            time += dt
            apex = max(apex, y)

            if y <= 0, steps > 1 {
                let fraction = previousY / max(previousY - y, 0.0001)
                x -= vx * dt * (1 - fraction)
                time -= dt * (1 - fraction)
                break
            }
        }

        return FlightResult(
            carryFeet: max(x, 0) / 0.3048,
            hangTimeSeconds: max(time, 0),
            apexFeet: apex / 0.3048
        )
    }
}
