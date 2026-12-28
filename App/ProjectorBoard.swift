import DerbyCore
import SwiftUI

struct ProjectorBoard: View {
    @EnvironmentObject private var session: SessionModel

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()
            VStack(alignment: .leading, spacing: 18) {
                header
                if let game = session.game {
                    if game.sessionComplete || session.screen == .finished {
                        leaderboard(game)
                    } else if session.screen == .betweenHitters {
                        betweenHitters(game)
                    } else {
                        liveBoard(game)
                    }
                } else {
                    Text("Set up the derby on the phone.")
                        .font(.largeTitle.weight(.semibold))
                }
                Spacer()
            }
            .padding(36)
            .foregroundStyle(Theme.ink)
        }
    }

    private var header: some View {
        HStack {
            Text("Home Run Derby")
                .font(.system(size: 42, weight: .bold, design: .rounded))
            Spacer()
            Text("Fence \(Int(session.fenceFeet)) ft")
                .font(.title2.weight(.semibold))
                .foregroundStyle(Theme.muted)
        }
    }

    private func liveBoard(_ game: DerbyGame) -> some View {
        VStack(alignment: .leading, spacing: 20) {
            Text(game.currentHitter.name)
                .font(.system(size: 56, weight: .semibold, design: .rounded))
            Text(swingLine(game))
                .font(.title2)
                .foregroundStyle(Theme.muted)

            if let posted = session.lastPosted {
                resultBlock(posted)
            } else {
                Text(session.waitingForHit ? "Hit" : session.statusMessage)
                    .font(.system(size: 64, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.action)
            }

            FieldScene(
                carryFeet: session.lastFlight?.carryFeet,
                fenceFeet: session.fenceFeet
            )
            .frame(height: 220)

            scoreRow(game.currentHitter)
        }
    }

    private func resultBlock(_ posted: PostedSwing) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            switch posted {
            case let .measured(speed, _, carry, homer):
                Text(homer ? "HOME RUN" : "IN PLAY")
                    .font(.system(size: 54, weight: .heavy, design: .rounded))
                    .foregroundStyle(homer ? Theme.homer : Theme.ink)
                Text("\(Int(speed.rounded())) mph")
                    .font(.system(size: 40, weight: .semibold, design: .rounded))
                Text("Estimated \(Int(carry.rounded())) ft")
                    .font(.system(size: 40, weight: .semibold, design: .rounded))
            case .failedTrack:
                Text("NO READ")
                    .font(.system(size: 54, weight: .heavy, design: .rounded))
                    .foregroundStyle(Theme.warning)
                Text("Swing counted. No distance.")
                    .font(.title2)
                    .foregroundStyle(Theme.muted)
            }
        }
    }

    private func scoreRow(_ hitter: HitterStanding) -> some View {
        HStack(spacing: 28) {
            scoreChip("Home runs", "\(hitter.homeRuns)")
            scoreChip("Longest", "\(Int(hitter.longestFeet.rounded())) ft")
            scoreChip("Total", "\(Int(hitter.totalFeet.rounded())) ft")
        }
    }

    private func scoreChip(_ title: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title.uppercased())
                .font(.caption.weight(.semibold))
                .foregroundStyle(Theme.muted)
            Text(value)
                .font(.title.weight(.semibold))
        }
        .padding(16)
        .background(Theme.panel, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private func betweenHitters(_ game: DerbyGame) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("\(game.currentHitter.name) is up")
                .font(.system(size: 48, weight: .semibold, design: .rounded))
            leaderboard(game)
        }
    }

    private func leaderboard(_ game: DerbyGame) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(game.sessionComplete ? "Final" : "Leaderboard")
                .font(.largeTitle.weight(.bold))
            ForEach(Array(game.rankedStandings.enumerated()), id: \.element.id) { index, hitter in
                HStack {
                    Text("\(index + 1). \(hitter.name)")
                        .font(.title.weight(.semibold))
                    Spacer()
                    Text("\(hitter.homeRuns) HR")
                    Text("\(Int(hitter.totalFeet.rounded())) ft")
                        .foregroundStyle(Theme.muted)
                }
                .padding(.vertical, 6)
            }
            if let leader = game.leader, game.sessionComplete {
                Text("\(leader.name) wins")
                    .font(.title.weight(.bold))
                    .foregroundStyle(Theme.homer)
                    .padding(.top, 8)
            }
        }
    }

    private func swingLine(_ game: DerbyGame) -> String {
        let taken = game.currentHitter.swingsTaken
        if taken >= DerbyGame.swingsPerTurn {
            return "Bonus swing until a ball stays in"
        }
        return "Swing \(taken + 1) of \(DerbyGame.swingsPerTurn)"
    }
}

struct FieldScene: View {
    var carryFeet: Double?
    var fenceFeet: Double

    var body: some View {
        Canvas { context, size in
            let field = CGRect(origin: .zero, size: size)
            context.fill(Path(roundedRect: field, cornerRadius: 18), with: .color(Theme.field))

            let dirt = CGRect(x: 16, y: size.height * 0.62, width: size.width - 32, height: size.height * 0.28)
            context.fill(Path(ellipseIn: dirt), with: .color(Theme.dirt))

            let maxFeet = max(fenceFeet * 1.35, 400)
            let fenceX = 24 + (size.width - 48) * CGFloat(fenceFeet / maxFeet)
            var fence = Path()
            fence.move(to: CGPoint(x: fenceX, y: 18))
            fence.addLine(to: CGPoint(x: fenceX, y: size.height - 18))
            context.stroke(fence, with: .color(Theme.fence), lineWidth: 4)

            if let carryFeet {
                let x = 24 + (size.width - 48) * CGFloat(min(carryFeet, maxFeet) / maxFeet)
                let ball = CGRect(x: x - 8, y: size.height * 0.42, width: 16, height: 16)
                context.fill(Path(ellipseIn: ball), with: .color(.white))
            }
        }
        .overlay(alignment: .bottomLeading) {
            Text("Estimated landing")
                .font(.caption.weight(.semibold))
                .padding(10)
                .foregroundStyle(Theme.ink)
        }
    }
}
