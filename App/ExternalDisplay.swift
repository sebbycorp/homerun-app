import SwiftUI
import UIKit

@MainActor
final class ExternalDisplayController: ObservableObject {
    private var window: UIWindow?
    private weak var session: SessionModel?
    private var observers: [NSObjectProtocol] = []

    func attach(session: SessionModel) {
        self.session = session
        if observers.isEmpty {
            let center = NotificationCenter.default
            observers.append(center.addObserver(forName: UIScreen.didConnectNotification, object: nil, queue: .main) { [weak self] _ in
                Task { @MainActor in self?.refresh() }
            })
            observers.append(center.addObserver(forName: UIScreen.didDisconnectNotification, object: nil, queue: .main) { [weak self] _ in
                Task { @MainActor in self?.refresh() }
            })
        }
        refresh()
    }

    func refresh() {
        guard let session else { return }
        let screens = UIScreen.screens
        session.externalDisplayConnected = screens.count > 1
        guard screens.count > 1 else {
            window?.isHidden = true
            window = nil
            return
        }
        let screen = screens[1]
        if window?.screen != screen {
            let window = UIWindow(frame: screen.bounds)
            window.screen = screen
            window.rootViewController = UIHostingController(rootView: ProjectorBoard().environmentObject(session))
            window.isHidden = false
            self.window = window
        }
    }
}
