import SwiftUI

struct ReviewView: View {
    @EnvironmentObject private var session: SessionModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text("Confirm the swing")
                    .font(.largeTitle.weight(.semibold))

                Text(session.statusMessage)
                    .foregroundStyle(Theme.warning)

                numberField("Exit speed, mph", value: speedBinding)
                numberField("Launch angle, degrees", value: launchBinding)
                Text("A clean track posts itself. This screen appears only when the track fails or the numbers are outside a normal swing.")
                    .font(.footnote)
                    .foregroundStyle(Theme.muted)

                Button("Post swing") {
                    session.confirmDraft()
                    Task {
                        try? await Task.sleep(nanoseconds: 1_500_000_000)
                        if session.game?.currentTurnComplete != true {
                            await session.armForNextSwing()
                        }
                    }
                }
                .font(.headline)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(session.draft?.canConfirm == true ? Theme.action : Theme.panel, in: Capsule())
                .foregroundStyle(session.draft?.canConfirm == true ? Theme.background : Theme.muted)
                .disabled(session.draft?.canConfirm != true)

                if session.game?.canRetakeFailedTrack == true, session.draft?.estimateFailed == true {
                    Button("Retake, camera miss") {
                        session.retakeFailedSwing()
                    }
                    .frame(maxWidth: .infinity)
                }

                Button("Count swing with no read") {
                    session.skipFailedSwing()
                }
                .frame(maxWidth: .infinity)
                .foregroundStyle(Theme.muted)
            }
            .padding(24)
        }
    }

    private var speedBinding: Binding<String> {
        Binding(
            get: { session.draft?.exitSpeedMph.map { String(format: "%.0f", $0) } ?? "" },
            set: { session.draft?.exitSpeedMph = Double($0) }
        )
    }

    private var launchBinding: Binding<String> {
        Binding(
            get: { session.draft?.launchAngleDegrees.map { String(format: "%.0f", $0) } ?? "" },
            set: { session.draft?.launchAngleDegrees = Double($0) }
        )
    }

    private func numberField(_ title: String, value: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.subheadline)
                .foregroundStyle(Theme.muted)
            TextField(title, text: value)
                .keyboardType(.decimalPad)
                .padding(12)
                .background(Theme.panel, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
    }
}
