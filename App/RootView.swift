import SwiftUI

struct RootView: View {
    @EnvironmentObject private var session: SessionModel

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()
            switch session.screen {
            case .setup:
                SetupView()
            case .play:
                PlayView()
            case .review:
                ReviewView()
            case .betweenHitters:
                BetweenHittersView()
            case .finished:
                FinishedView()
            }
        }
        .foregroundStyle(Theme.ink)
        .onAppear {
            session.display.attach(session: session)
        }
    }
}
