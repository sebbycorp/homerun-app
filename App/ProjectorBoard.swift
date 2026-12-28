import DerbyCore
import SwiftUI

struct ProjectorBoard: View {
    @EnvironmentObject private var session: SessionModel

    var body: some View {
        GeometryReader { geo in
            let compact = geo.size.height < 420 || geo.size.width < 700
            ZStack {
                boardBackground
                VStack(alignment: .leading, spacing: compact ? 8 : 16) {
                    header(compact: compact)
                    if let game = session.game {
                        if game.sessionComplete || session.screen == .finished {
                            leaderboard(game, compact: compact)
                        } else if session.screen == .betweenHitters {
                            betweenHitters(game, compact: compact)
                        } else {
                            liveBoard(game, compact: compact)
                        }
                    } else {
                        Text("Set up the derby on the phone.")
                            .font(compact ? .title2.weight(.semibold) : .largeTitle.weight(.semibold))
                    }
                    Spacer(minLength: 0)
                }
                .padding(compact ? 12 : 32)
                .foregroundStyle(Theme.boardInk)
            }
        }
    }

    private var boardBackground: some View {
        LinearGradient(
            colors: [Theme.skyTop, Theme.skyBottom, Theme.grass],
            startPoint: .top,
            endPoint: .bottom
        )
        .ignoresSafeArea()
    }

    private func header(compact: Bool) -> some View {
        HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Home Run Derby")
                    .font(.system(size: compact ? 20 : 40, weight: .black, design: .rounded))
                if compact {
                    Text("Fence \(Int(session.fenceFeet)) ft")
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Theme.chalk.opacity(0.85), in: Capsule())
                }
            }
            Spacer()
            if !compact {
                Text("Fence \(Int(session.fenceFeet)) ft")
                    .font(.system(size: 22, weight: .bold, design: .rounded))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Theme.chalk.opacity(0.85), in: Capsule())
            }
        }
    }

    private func liveBoard(_ game: DerbyGame, compact: Bool) -> some View {
        VStack(alignment: .leading, spacing: compact ? 8 : 14) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(game.currentHitter.name)
                        .font(.system(size: compact ? 22 : 48, weight: .heavy, design: .rounded))
                    Text(swingLine(game))
                        .font(.system(size: compact ? 13 : 22, weight: .semibold, design: .rounded))
                        .foregroundStyle(Theme.night.opacity(0.75))
                }
                Spacer()
                runningScore(game.currentHitter.smashPoints, compact: compact)
            }

            if let posted = session.lastPosted {
                resultBlock(posted, smash: game.lastSmash, compact: compact)
            } else {
                Text(session.waitingForHit ? "Hit" : session.statusMessage)
                    .font(.system(size: compact ? 28 : 64, weight: .black, design: .rounded))
                    .foregroundStyle(Theme.smash)
            }

            CartoonField(
                carryFeet: session.lastFlight?.carryFeet,
                fenceFeet: session.fenceFeet,
                smash: game.lastSmash,
                compact: compact
            )
            .frame(maxHeight: compact ? 132 : .infinity)
            .frame(minHeight: compact ? 120 : 360)

            if !compact {
                scoreRow(game.currentHitter)
            }
        }
    }

    private func runningScore(_ points: Int, compact: Bool) -> some View {
        VStack(alignment: .trailing, spacing: 0) {
            Text("SCORE")
                .font(.system(size: compact ? 11 : 16, weight: .heavy, design: .rounded))
                .foregroundStyle(Theme.night.opacity(0.7))
            Text("\(points)")
                .font(.system(size: compact ? 32 : 72, weight: .black, design: .rounded))
                .foregroundStyle(Theme.night)
                .monospacedDigit()
        }
        .padding(.horizontal, compact ? 10 : 16)
        .padding(.vertical, compact ? 6 : 10)
        .background(Theme.scoreGold, in: RoundedRectangle(cornerRadius: compact ? 12 : 18, style: .continuous))
    }

    private func resultBlock(_ posted: PostedSwing, smash: SmashResult?, compact: Bool) -> some View {
        VStack(alignment: .leading, spacing: compact ? 2 : 6) {
            switch posted {
            case let .measured(speed, _, carry, homer):
                HStack(alignment: .firstTextBaseline, spacing: compact ? 8 : 16) {
                    Text(smashHeadline(smash))
                        .font(.system(size: compact ? 26 : 56, weight: .black, design: .rounded))
                        .foregroundStyle(Theme.smash)
                    if let smash, smash.smashedAnything {
                        Text("+\(smash.points)")
                            .font(.system(size: compact ? 26 : 56, weight: .black, design: .rounded))
                            .foregroundStyle(Theme.night)
                    }
                }
                Text(homer ? "HOME RUN" : "IN PLAY")
                    .font(.system(size: compact ? 16 : 28, weight: .heavy, design: .rounded))
                    .foregroundStyle(homer ? Theme.smash : Theme.night)
                HStack(spacing: compact ? 12 : 24) {
                    Text("\(Int(speed.rounded())) mph")
                    Text("Estimated \(Int(carry.rounded())) ft")
                }
                .font(.system(size: compact ? 15 : 32, weight: .bold, design: .rounded))
            case .failedTrack:
                Text("NO READ")
                    .font(.system(size: compact ? 26 : 54, weight: .black, design: .rounded))
                    .foregroundStyle(Theme.warning)
                Text("Swing counted. No smash.")
                    .font(.system(size: compact ? 13 : 22, weight: .semibold, design: .rounded))
                    .foregroundStyle(Theme.night.opacity(0.75))
            }
        }
    }

    private func smashHeadline(_ smash: SmashResult?) -> String {
        guard let smash else { return "IN PLAY" }
        if smash.clearedField { return "FIELD CLEARED!" }
        if smash.smashedAnything { return "SMASH!" }
        return "NO SMASH"
    }

    private func scoreRow(_ hitter: HitterStanding) -> some View {
        HStack(spacing: 18) {
            scoreChip("Home runs", "\(hitter.homeRuns)")
            scoreChip("Longest", "\(Int(hitter.longestFeet.rounded())) ft")
            scoreChip("Total", "\(Int(hitter.totalFeet.rounded())) ft")
        }
    }

    private func scoreChip(_ title: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title.uppercased())
                .font(.caption.weight(.heavy))
                .foregroundStyle(Theme.night.opacity(0.65))
            Text(value)
                .font(.title.weight(.heavy))
        }
        .padding(14)
        .background(Theme.chalk.opacity(0.88), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private func betweenHitters(_ game: DerbyGame, compact: Bool) -> some View {
        VStack(alignment: .leading, spacing: compact ? 8 : 16) {
            Text("\(game.currentHitter.name) is up")
                .font(.system(size: compact ? 24 : 48, weight: .heavy, design: .rounded))
            leaderboard(game, compact: compact)
        }
    }

    private func leaderboard(_ game: DerbyGame, compact: Bool) -> some View {
        VStack(alignment: .leading, spacing: compact ? 6 : 12) {
            Text(game.sessionComplete ? "Final" : "Leaderboard")
                .font(.system(size: compact ? 22 : 36, weight: .black, design: .rounded))
            ForEach(Array(game.rankedStandings.enumerated()), id: \.element.id) { index, hitter in
                HStack {
                    Text("\(index + 1). \(hitter.name)")
                        .font(.system(size: compact ? 16 : 28, weight: .bold, design: .rounded))
                    Spacer()
                    Text("\(hitter.smashPoints) pts")
                        .font(.system(size: compact ? 16 : 28, weight: .black, design: .rounded))
                    Text("\(hitter.homeRuns) HR")
                        .font(.system(size: compact ? 13 : 22, weight: .semibold, design: .rounded))
                    if !compact {
                        Text("\(Int(hitter.totalFeet.rounded())) ft")
                            .foregroundStyle(Theme.night.opacity(0.7))
                    }
                }
                .padding(.vertical, compact ? 2 : 6)
            }
            if let leader = game.leader, game.sessionComplete {
                Text("\(leader.name) wins")
                    .font(.system(size: compact ? 20 : 32, weight: .black, design: .rounded))
                    .foregroundStyle(Theme.smash)
                    .padding(.top, 8)
            }
        }
    }

    private func swingLine(_ game: DerbyGame) -> String {
        let taken = game.currentHitter.swingsTaken
        if session.lastPosted != nil {
            if taken > DerbyGame.swingsPerTurn {
                return "Bonus swing"
            }
            return "Swing \(max(taken, 1)) of \(DerbyGame.swingsPerTurn)"
        }
        if taken >= DerbyGame.swingsPerTurn {
            return "Bonus swing until a ball stays in"
        }
        return "Swing \(taken + 1) of \(DerbyGame.swingsPerTurn)"
    }
}
