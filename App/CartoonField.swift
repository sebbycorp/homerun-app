import DerbyCore
import SwiftUI

struct CartoonField: View {
    var carryFeet: Double?
    var fenceFeet: Double
    var smash: SmashResult?
    var compact: Bool = false

    private var maxFeet: Double { max(fenceFeet * 1.45, 520) }

    var body: some View {
        GeometryReader { geo in
            let size = geo.size
            ZStack(alignment: .topLeading) {
                fieldPaint(size: size)
                ForEach(SmashBoard.targets) { target in
                    let broken = smash?.broken.contains(where: { $0.id == target.id }) == true
                    CartoonTargetView(target: target, broken: broken, compact: compact)
                        .position(targetPoint(target.distanceFeet, in: size))
                }
                if let carryFeet {
                    ballMark(carryFeet: carryFeet, size: size)
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: compact ? 14 : 22, style: .continuous))
        }
        .overlay(alignment: .bottomLeading) {
            Text("Estimated landing")
                .font(compact ? .caption2.weight(.bold) : .caption.weight(.bold))
                .padding(.horizontal, compact ? 8 : 12)
                .padding(.vertical, compact ? 4 : 6)
                .background(Theme.chalk.opacity(0.88), in: Capsule())
                .foregroundStyle(Theme.boardInk)
                .padding(compact ? 8 : 12)
        }
    }

    private func fieldPaint(size: CGSize) -> some View {
        Canvas { context, canvasSize in
            let sky = Path(CGRect(origin: .zero, size: canvasSize))
            context.fill(
                sky,
                with: .linearGradient(
                    Gradient(colors: [Theme.skyTop, Theme.skyBottom]),
                    startPoint: .zero,
                    endPoint: CGPoint(x: 0, y: canvasSize.height * 0.55)
                )
            )

            drawCloud(context: context, at: CGPoint(x: canvasSize.width * 0.18, y: canvasSize.height * 0.16), scale: compact ? 0.7 : 1)
            drawCloud(context: context, at: CGPoint(x: canvasSize.width * 0.62, y: canvasSize.height * 0.12), scale: compact ? 0.55 : 0.85)

            var hills = Path()
            hills.move(to: CGPoint(x: 0, y: canvasSize.height * 0.42))
            hills.addQuadCurve(
                to: CGPoint(x: canvasSize.width, y: canvasSize.height * 0.40),
                control: CGPoint(x: canvasSize.width * 0.5, y: canvasSize.height * 0.28)
            )
            hills.addLine(to: CGPoint(x: canvasSize.width, y: canvasSize.height))
            hills.addLine(to: CGPoint(x: 0, y: canvasSize.height))
            hills.closeSubpath()
            context.fill(hills, with: .color(Theme.grassDark))

            var grass = Path()
            grass.move(to: CGPoint(x: 0, y: canvasSize.height * 0.50))
            grass.addQuadCurve(
                to: CGPoint(x: canvasSize.width, y: canvasSize.height * 0.48),
                control: CGPoint(x: canvasSize.width * 0.45, y: canvasSize.height * 0.38)
            )
            grass.addLine(to: CGPoint(x: canvasSize.width, y: canvasSize.height))
            grass.addLine(to: CGPoint(x: 0, y: canvasSize.height))
            grass.closeSubpath()
            context.fill(grass, with: .color(Theme.grass))

            let diamond = CGRect(
                x: canvasSize.width * 0.02,
                y: canvasSize.height * 0.58,
                width: canvasSize.width * 0.28,
                height: canvasSize.height * 0.30
            )
            context.fill(Path(ellipseIn: diamond), with: .color(Theme.clay))
            context.stroke(Path(ellipseIn: diamond.insetBy(dx: 6, dy: 6)), with: .color(Theme.clayDark), lineWidth: 3)

            let plate = CGRect(x: canvasSize.width * 0.07, y: canvasSize.height * 0.70, width: compact ? 10 : 16, height: compact ? 10 : 16)
            context.fill(Path(ellipseIn: plate), with: .color(Theme.chalk))

            let fenceX = xPosition(fenceFeet, width: canvasSize.width)
            var wall = Path()
            wall.addRoundedRect(
                in: CGRect(x: fenceX - 7, y: canvasSize.height * 0.34, width: 14, height: canvasSize.height * 0.52),
                cornerSize: CGSize(width: 4, height: 4)
            )
            context.fill(wall, with: .color(Theme.fence))
            context.stroke(wall, with: .color(Theme.boardInk.opacity(0.35)), lineWidth: 2)

            let stripeCount = compact ? 4 : 6
            for index in 0..<stripeCount {
                let y = canvasSize.height * 0.38 + CGFloat(index) * (canvasSize.height * 0.07)
                var stripe = Path()
                stripe.move(to: CGPoint(x: fenceX - 7, y: y))
                stripe.addLine(to: CGPoint(x: fenceX + 7, y: y))
                context.stroke(stripe, with: .color(Theme.chalk.opacity(0.7)), lineWidth: 2)
            }
        }
        .overlay(alignment: .top) {
            GeometryReader { geo in
                Text("\(Int(fenceFeet)) ft")
                    .font(.system(size: compact ? 10 : 14, weight: .heavy, design: .rounded))
                    .foregroundStyle(Theme.chalk)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Theme.fence, in: Capsule())
                    .position(x: xPosition(fenceFeet, width: geo.size.width), y: geo.size.height * 0.30)
            }
        }
    }

    private func ballMark(carryFeet: Double, size: CGSize) -> some View {
        let point = landingPoint(carryFeet, in: size)
        return ZStack {
            Circle()
                .fill(Theme.chalk)
                .frame(width: compact ? 14 : 22, height: compact ? 14 : 22)
                .overlay(Circle().stroke(Theme.smash, lineWidth: 2))
            Circle()
                .stroke(Theme.smash.opacity(0.55), lineWidth: 3)
                .frame(width: compact ? 26 : 40, height: compact ? 26 : 40)
        }
        .position(point)
        .shadow(color: .black.opacity(0.25), radius: 3, y: 2)
    }

    private func targetPoint(_ feet: Double, in size: CGSize) -> CGPoint {
        CGPoint(x: xPosition(feet, width: size.width), y: size.height * (compact ? 0.62 : 0.60))
    }

    private func landingPoint(_ feet: Double, in size: CGSize) -> CGPoint {
        CGPoint(x: xPosition(min(feet, maxFeet), width: size.width), y: size.height * 0.48)
    }

    private func xPosition(_ feet: Double, width: CGFloat) -> CGFloat {
        let pad: CGFloat = compact ? 18 : 36
        let usable = max(width - pad * 2, 1)
        return pad + usable * CGFloat(min(max(feet, 0), maxFeet) / maxFeet)
    }

    private func drawCloud(context: GraphicsContext, at point: CGPoint, scale: CGFloat) {
        let puff = { (dx: CGFloat, dy: CGFloat, w: CGFloat, h: CGFloat) in
            Path(ellipseIn: CGRect(x: point.x + dx * scale, y: point.y + dy * scale, width: w * scale, height: h * scale))
        }
        context.fill(puff(-28, 4, 46, 28), with: .color(.white.opacity(0.92)))
        context.fill(puff(-8, -10, 52, 36), with: .color(.white.opacity(0.95)))
        context.fill(puff(18, 2, 40, 26), with: .color(.white.opacity(0.9)))
    }
}

struct CartoonTargetView: View {
    var target: SmashTarget
    var broken: Bool
    var compact: Bool

    var body: some View {
        VStack(spacing: compact ? 2 : 4) {
            ZStack {
                targetBody
                    .rotationEffect(.degrees(broken ? -18 : 0))
                    .offset(y: broken ? 6 : 0)
                    .opacity(broken ? 0.72 : 1)
                if broken {
                    smashBurst
                }
            }
            .frame(width: compact ? 36 : 78, height: compact ? 32 : 68)

            if !compact {
                Text(target.name)
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .foregroundStyle(broken ? Theme.smash : Theme.boardInk)
                    .lineLimit(1)
                Text(broken ? "DOWN" : "\(target.points)")
                    .font(.system(size: 13, weight: .heavy, design: .rounded))
                    .foregroundStyle(broken ? Theme.smash : Theme.night)
            }
        }
        .frame(width: compact ? 44 : 92)
    }

    @ViewBuilder
    private var targetBody: some View {
        switch target.id {
        case "cooler":
            cooler
        case "picnic":
            picnic
        case "dugout":
            dugout
        case "banner":
            banner
        case "scoreboard":
            scoreboard
        case "bleachers":
            bleachers
        default:
            jumbotron
        }
    }

    private var cooler: some View {
        VStack(spacing: 0) {
            RoundedRectangle(cornerRadius: 3)
                .fill(Color(red: 0.95, green: 0.95, blue: 0.97))
                .frame(width: compact ? 26 : 42, height: compact ? 7 : 10)
            RoundedRectangle(cornerRadius: 4)
                .fill(Color(red: 0.18, green: 0.52, blue: 0.86))
                .frame(width: compact ? 28 : 46, height: compact ? 16 : 26)
                .overlay(
                    RoundedRectangle(cornerRadius: 2)
                        .fill(Theme.scoreGold)
                        .frame(width: compact ? 8 : 12, height: compact ? 4 : 6)
                )
        }
    }

    private var picnic: some View {
        VStack(spacing: 0) {
            Capsule()
                .fill(Color(red: 0.72, green: 0.42, blue: 0.18))
                .frame(width: compact ? 30 : 50, height: compact ? 7 : 10)
            HStack(spacing: compact ? 10 : 18) {
                Rectangle().fill(Color(red: 0.45, green: 0.26, blue: 0.12)).frame(width: 3, height: compact ? 12 : 18)
                Rectangle().fill(Color(red: 0.45, green: 0.26, blue: 0.12)).frame(width: 3, height: compact ? 12 : 18)
            }
        }
    }

    private var dugout: some View {
        VStack(spacing: 0) {
            Triangle()
                .fill(Color(red: 0.78, green: 0.22, blue: 0.20))
                .frame(width: compact ? 30 : 50, height: compact ? 10 : 16)
            RoundedRectangle(cornerRadius: 3)
                .fill(Color(red: 0.93, green: 0.86, blue: 0.62))
                .frame(width: compact ? 28 : 46, height: compact ? 14 : 22)
                .overlay(
                    HStack(spacing: 4) {
                        Capsule().fill(Theme.night).frame(width: compact ? 5 : 8, height: compact ? 8 : 12)
                        Capsule().fill(Theme.night).frame(width: compact ? 5 : 8, height: compact ? 8 : 12)
                    }
                )
        }
    }

    private var banner: some View {
        HStack(alignment: .top, spacing: 2) {
            Rectangle()
                .fill(Theme.boardInk)
                .frame(width: 3, height: compact ? 26 : 42)
            Text("HR")
                .font(.system(size: compact ? 8 : 12, weight: .black, design: .rounded))
                .foregroundStyle(Theme.chalk)
                .padding(.horizontal, compact ? 4 : 7)
                .padding(.vertical, compact ? 3 : 5)
                .background(Theme.smash, in: RoundedRectangle(cornerRadius: 3))
        }
    }

    private var scoreboard: some View {
        VStack(spacing: 2) {
            RoundedRectangle(cornerRadius: 4)
                .fill(Theme.night)
                .frame(width: compact ? 30 : 50, height: compact ? 18 : 28)
                .overlay(
                    Text("00")
                        .font(.system(size: compact ? 9 : 14, weight: .black, design: .rounded))
                        .foregroundStyle(Theme.scoreGold)
                )
            HStack(spacing: compact ? 10 : 16) {
                Rectangle().fill(Theme.boardInk).frame(width: 3, height: compact ? 8 : 12)
                Rectangle().fill(Theme.boardInk).frame(width: 3, height: compact ? 8 : 12)
            }
        }
    }

    private var bleachers: some View {
        VStack(spacing: 2) {
            ForEach(0..<3, id: \.self) { row in
                RoundedRectangle(cornerRadius: 2)
                    .fill(row == 1 ? Color(red: 0.20, green: 0.46, blue: 0.78) : Color(red: 0.16, green: 0.38, blue: 0.68))
                    .frame(width: compact ? CGFloat(22 + row * 4) : CGFloat(34 + row * 8), height: compact ? 5 : 8)
            }
        }
    }

    private var jumbotron: some View {
        VStack(spacing: 2) {
            RoundedRectangle(cornerRadius: 5)
                .fill(Color(red: 0.12, green: 0.14, blue: 0.18))
                .frame(width: compact ? 32 : 54, height: compact ? 18 : 30)
                .overlay(
                    RoundedRectangle(cornerRadius: 3)
                        .fill(Color(red: 0.20, green: 0.72, blue: 0.42))
                        .padding(compact ? 3 : 5)
                )
            Rectangle()
                .fill(Theme.boardInk)
                .frame(width: 4, height: compact ? 8 : 12)
        }
    }

    private var smashBurst: some View {
        ZStack {
            ForEach(0..<6, id: \.self) { index in
                Capsule()
                    .fill(Theme.scoreGold)
                    .frame(width: compact ? 3 : 4, height: compact ? 10 : 16)
                    .offset(y: compact ? -14 : -22)
                    .rotationEffect(.degrees(Double(index) * 60))
            }
            Text("POW")
                .font(.system(size: compact ? 8 : 11, weight: .black, design: .rounded))
                .foregroundStyle(Theme.smash)
                .padding(.horizontal, 4)
                .background(Theme.chalk, in: Capsule())
                .offset(y: compact ? -18 : -28)
        }
    }
}

private struct Triangle: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.midX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}
