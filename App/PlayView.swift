import SwiftUI
import UIKit

struct PlayView: View {
    @EnvironmentObject private var session: SessionModel

    var body: some View {
        VStack(spacing: 14) {
            if session.camera.permissionDenied {
                permissionCard
            } else {
                if !session.externalDisplayConnected {
                    ProjectorBoard()
                        .frame(maxHeight: 360)
                        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                }

                CameraPreview(session: session.camera.session)
                    .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                    .overlay(alignment: .top) {
                        VStack(spacing: 6) {
                            Text(session.camera.statusMessage)
                            Text(session.ballOnTee ? "Ball on the tee" : "Find the ball on the tee")
                            if session.camera.systemPressureElevated {
                                Text("Phone is warm. Frame rate may drop.")
                            }
                            if session.externalDisplayConnected {
                                Text("Projector board is on the external display")
                            } else {
                                Text("AirPlay mirrors this screen until a projector connects")
                            }
                        }
                        .font(.footnote.weight(.medium))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(.black.opacity(0.55), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .padding(.top, 12)
                    }
                    .frame(maxHeight: .infinity)

                Text(session.statusMessage)
                    .foregroundStyle(Theme.muted)

                if let saveError = session.saveError {
                    Text(saveError)
                        .foregroundStyle(Theme.warning)
                }

                Button("End session") {
                    session.endSession()
                }
                .foregroundStyle(Theme.muted)
            }
        }
        .padding(20)
    }

    private var permissionCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Camera access is off")
                .font(.title2.weight(.semibold))
            Text("Home Run Derby needs the camera to film the tee and read the ball.")
                .foregroundStyle(Theme.muted)
            Button("Open Settings") {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(url)
                }
            }
            .font(.headline)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(Theme.action, in: Capsule())
            .foregroundStyle(Theme.background)
            Spacer()
        }
        .padding(.top, 24)
    }
}
