import DerbyCore
import SwiftUI

struct SetupView: View {
    @EnvironmentObject private var session: SessionModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                Text("Home Run Derby")
                    .font(.largeTitle.weight(.semibold))
                Text("Set the phone side-on to the tee, then AirPlay this phone to the projector. The same phone films the hit and drives the game.")
                    .foregroundStyle(Theme.muted)
                    .fixedSize(horizontal: false, vertical: true)

                VStack(alignment: .leading, spacing: 10) {
                    guideRow("Stand the phone on a stable base, side-on to the tee.")
                    guideRow("Keep the ball and the first stretch of flight in frame.")
                    guideRow("Use daylight or a bright bay. Short exposure needs light.")
                    guideRow("Turn off Adaptive Power Mode if the phone sleeps mid-round.")
                    guideRow("AirPlay from Control Center before the first swing.")
                    guideRow("Farther hits smash more targets on the projector and score more points.")
                }
                .padding(16)
                .background(Theme.panel, in: RoundedRectangle(cornerRadius: 18, style: .continuous))

                VStack(alignment: .leading, spacing: 8) {
                    Text("Camera to ball")
                        .font(.headline)
                    Text("\(Int(session.cameraDistanceFeet)) feet")
                        .font(.title.monospacedDigit())
                    Slider(value: $session.cameraDistanceFeet, in: 4...20, step: 1)
                        .tint(Theme.action)
                    Text("This distance turns the ball’s path in the video into speed.")
                        .font(.footnote)
                        .foregroundStyle(Theme.muted)
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("Fence")
                        .font(.headline)
                    Picker("Fence", selection: $session.fenceFeet) {
                        ForEach(DerbyGame.allowedFences, id: \.self) { fence in
                            Text("\(Int(fence)) ft").tag(fence)
                        }
                    }
                    .pickerStyle(.segmented)
                }

                VStack(alignment: .leading, spacing: 10) {
                    Text("Hitters")
                        .font(.headline)
                    ForEach(session.hitterNames.indices, id: \.self) { index in
                        TextField("Hitter \(index + 1)", text: $session.hitterNames[index])
                            .padding(12)
                            .background(Theme.panel, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }
                    HStack {
                        if session.hitterNames.count < 4 {
                            Button("Add hitter") {
                                session.hitterNames.append("Hitter \(session.hitterNames.count + 1)")
                            }
                        }
                        if session.hitterNames.count > 1 {
                            Button("Remove last") {
                                session.hitterNames.removeLast()
                            }
                        }
                    }
                    .foregroundStyle(Theme.action)
                }

                if !session.statusMessage.isEmpty {
                    Text(session.statusMessage)
                        .foregroundStyle(Theme.warning)
                }

                Button {
                    Task { await session.startSession() }
                } label: {
                    Text("Start derby")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(Theme.action, in: Capsule())
                        .foregroundStyle(Theme.background)
                }
            }
            .padding(24)
        }
    }

    private func guideRow(_ text: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Circle()
                .fill(Theme.action)
                .frame(width: 7, height: 7)
                .padding(.top, 6)
            Text(text)
                .foregroundStyle(Theme.ink)
        }
    }
}
