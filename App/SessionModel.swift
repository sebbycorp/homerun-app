import DerbyCore
import Foundation
import SwiftUI
import UIKit

enum AppScreen {
    case setup
    case play
    case review
    case betweenHitters
    case finished
}

@MainActor
final class SessionModel: ObservableObject {
    @Published var screen: AppScreen = .setup
    @Published var cameraDistanceFeet = 10.0
    @Published var fenceFeet = 300.0
    @Published var hitterNames = ["Hitter 1"]
    @Published var draft: ReviewDraft?
    @Published var clipURL: URL?
    @Published var lastFlight: FlightResult?
    @Published var lastPosted: PostedSwing?
    @Published var statusMessage = ""
    @Published var ballOnTee = false
    @Published var waitingForHit = false
    @Published var game: DerbyGame?
    @Published var externalDisplayConnected = false
    @Published var saveError: String?

    let camera = CameraSession()
    let display = ExternalDisplayController()

    private var teeBlob: BallTracker.Blob?
    private var flightBlobs: [(time: Double, blob: BallTracker.Blob)] = []
    private var collectingFlight = false
    private var lostFrames = 0
    private var arming = false

    private var log: ShotLog {
        let documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        return ShotLog(directory: documents.appendingPathComponent("Swings", isDirectory: true))
    }

    var scale: SceneScale {
        SceneScale(
            cameraDistanceFeet: cameraDistanceFeet,
            horizontalFieldOfViewDegrees: camera.fieldOfViewDegrees,
            frameWidthPixels: camera.frameWidthPixels,
            ballDiameterPixels: teeBlob?.diameterPixels
        )
    }

    func startSession() async {
        UIApplication.shared.isIdleTimerDisabled = true
        do {
            game = try DerbyGame(hitterNames: hitterNames, fenceFeet: fenceFeet)
        } catch {
            statusMessage = "Enter one to four hitter names."
            return
        }
        display.attach(session: self)
        await camera.prepare()
        camera.onFrame = { [weak self] buffer, time in
            self?.handleFrame(buffer, time: time)
        }
        screen = .play
        await armForNextSwing()
    }

    func armForNextSwing() async {
        guard let game, !game.sessionComplete, !game.currentTurnComplete else { return }
        flightBlobs = []
        collectingFlight = false
        lostFrames = 0
        waitingForHit = true
        statusMessage = "Waiting for the hit."
        arming = true
        do {
            if !camera.isRecording {
                try camera.startRecording()
            }
        } catch {
            statusMessage = "Recording could not start."
        }
        arming = false
    }

    func confirmDraft() {
        guard var draft, draft.canConfirm else { return }
        post(draft: draft)
        self.draft = draft
    }

    func skipFailedSwing() {
        postFailedTrack()
        draft = nil
        screen = .play
        Task { await armForNextSwing() }
    }

    func retakeFailedSwing() {
        guard var game, game.canRetakeFailedTrack else { return }
        if case .failedTrack = game.lastSwing {
            game.retakeFailedTrack()
            self.game = game
        }
        draft = nil
        lastPosted = nil
        screen = .play
        Task { await armForNextSwing() }
    }

    func advanceHitter() {
        guard var game else { return }
        game.advanceToNextHitter()
        self.game = game
        lastPosted = nil
        lastFlight = nil
        if game.sessionComplete {
            screen = .finished
            UIApplication.shared.isIdleTimerDisabled = false
        } else {
            screen = .play
            Task { await armForNextSwing() }
        }
    }

    func endSession() {
        camera.onFrame = nil
        UIApplication.shared.isIdleTimerDisabled = false
        screen = .setup
        game = nil
    }

    private func handleFrame(_ buffer: CVPixelBuffer, time: Double) {
        guard screen == .play, waitingForHit || collectingFlight else { return }
        let expected = expectedBallDiameterPixels()
        let near = collectingFlight ? flightBlobs.last.map { ($0.blob.x, $0.blob.y) } : teeBlob.map { ($0.x, $0.y) }
        let blob = BallTracker.findBall(in: buffer, expectedDiameterPixels: expected, near: near)

        if !collectingFlight {
            if let blob {
                teeBlob = blob
                ballOnTee = true
            } else {
                ballOnTee = teeBlob != nil
            }
            if let teeBlob, let blob {
                let jump = hypot(blob.x - teeBlob.x, blob.y - teeBlob.y)
                if jump > max(teeBlob.diameterPixels * 1.2, 12) {
                    collectingFlight = true
                    waitingForHit = false
                    flightBlobs = [(time, blob)]
                    statusMessage = "Reading the swing."
                }
            }
            return
        }

        if let blob {
            flightBlobs.append((time, blob))
            lostFrames = 0
        } else {
            lostFrames += 1
        }

        if flightBlobs.count >= 8 || lostFrames >= 3 {
            Task { await finishSwing() }
        }
    }

    private func finishSwing() async {
        guard collectingFlight else { return }
        collectingFlight = false
        waitingForHit = false
        var clip: URL?
        do {
            if camera.isRecording {
                clip = try await camera.stopRecording()
            }
        } catch {
            statusMessage = "The clip could not be saved."
        }
        clipURL = clip

        let samples = BallTracker.samples(from: flightBlobs)
        let estimate = ShotReader.estimate(samples: samples, scale: scale)
        let draft = ReviewDraft(estimate: estimate, cameraDistanceFeet: cameraDistanceFeet, clipFileName: clip?.lastPathComponent)
        self.draft = draft

        if draft.needsConfirm {
            statusMessage = draft.estimateFailed
                ? "The ball could not be tracked. Enter the swing or skip it."
                : "This reading is outside a normal swing. Correct it or confirm it."
            screen = .review
            return
        }

        post(draft: draft)
        try? await Task.sleep(nanoseconds: 2_500_000_000)
        guard let game else { return }
        if game.currentTurnComplete {
            screen = .betweenHitters
        } else {
            screen = .play
            await armForNextSwing()
        }
    }

    private func post(draft: ReviewDraft) {
        let input = draft.confirmedInput()
        let flight = FlightModel.fly(input)
        lastFlight = flight
        let homer = flight.isHomeRun(fenceFeet: fenceFeet)
        let posted = PostedSwing.measured(
            exitSpeedMph: input.exitSpeedMph,
            launchAngleDegrees: input.launchAngleDegrees,
            estimatedCarryFeet: flight.carryFeet,
            isHomeRun: homer
        )
        lastPosted = posted
        if var game {
            game.record(swing: posted)
            self.game = game
        }
        save(draft: draft, flight: flight, homer: homer)
        let smash = SmashBoard.smash(carryFeet: flight.carryFeet)
        if smash.clearedField {
            statusMessage = "Field cleared. \(smash.points) points."
        } else if smash.smashedAnything {
            statusMessage = "Smash. \(smash.points) points."
        } else {
            statusMessage = homer ? "Home run." : "Swing posted."
        }
        if game?.currentTurnComplete == true {
            screen = .betweenHitters
        } else {
            screen = .play
        }
    }

    private func postFailedTrack() {
        lastPosted = .failedTrack
        lastFlight = nil
        if var game {
            game.record(swing: .failedTrack)
            self.game = game
        }
        statusMessage = "No read. Swing counted."
        if game?.currentTurnComplete == true {
            screen = .betweenHitters
        }
    }

    private func save(draft: ReviewDraft, flight: FlightResult, homer: Bool) {
        guard let clipURL, let game else { return }
        let record = SwingRecord(
            id: UUID(),
            createdAt: Date(),
            hitterName: game.currentHitter.name,
            cameraDistanceFeet: cameraDistanceFeet,
            exitSpeedMph: draft.exitSpeedMph ?? 0,
            launchAngleDegrees: draft.launchAngleDegrees ?? 0,
            estimatedCarryFeet: flight.carryFeet,
            fenceFeet: fenceFeet,
            isHomeRun: homer,
            clipFileName: "\(UUID().uuidString).mov"
        )
        do {
            try log.save(record, clipURL: clipURL)
            saveError = nil
        } catch {
            saveError = "The swing could not be saved."
        }
    }

    private func expectedBallDiameterPixels() -> Double? {
        if let teeBlob { return teeBlob.diameterPixels }
        let scale = SceneScale(
            cameraDistanceFeet: cameraDistanceFeet,
            horizontalFieldOfViewDegrees: camera.fieldOfViewDegrees,
            frameWidthPixels: camera.frameWidthPixels,
            ballDiameterPixels: nil
        )
        guard scale.feetPerPixelFromDistance > 0 else { return nil }
        return SceneScale.regulationBallDiameterFeet / scale.feetPerPixelFromDistance
    }
}
