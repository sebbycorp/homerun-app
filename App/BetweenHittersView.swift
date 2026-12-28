import SwiftUI

struct BetweenHittersView: View {
    @EnvironmentObject private var session: SessionModel

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            ProjectorBoard()
            Button(nextTitle) {
                session.advanceHitter()
            }
            .font(.headline)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(Theme.action, in: Capsule())
            .foregroundStyle(Theme.background)
        }
        .padding(20)
    }

    private var nextTitle: String {
        guard let game = session.game else { return "Continue" }
        if game.currentHitterIndex + 1 < game.standings.count {
            return "Next hitter"
        }
        return "Show final"
    }
}

struct FinishedView: View {
    @EnvironmentObject private var session: SessionModel

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            ProjectorBoard()
            Button("New derby") {
                session.endSession()
            }
            .font(.headline)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(Theme.action, in: Capsule())
            .foregroundStyle(Theme.background)
        }
        .padding(20)
    }
}
