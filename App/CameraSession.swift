import AVFoundation
import Combine
import CoreMedia
import Foundation

@MainActor
final class CameraSession: NSObject, ObservableObject {
    @Published var permissionDenied = false
    @Published var isRecording = false
    @Published var frameRate: Double = 0
    @Published var fieldOfViewDegrees: Double = 70
    @Published var frameWidthPixels: Double = 1920
    @Published var statusMessage = "Camera is starting."
    @Published var lastClipURL: URL?
    @Published var systemPressureElevated = false

    let session = AVCaptureSession()

    var onFrame: ((CVPixelBuffer, Double) -> Void)?

    private let movieOutput = AVCaptureMovieFileOutput()
    private let videoOutput = AVCaptureVideoDataOutput()
    private let videoQueue = DispatchQueue(label: "derby.camera.frames")
    private var stopContinuation: CheckedContinuation<URL, Error>?
    private var pressureObservation: NSKeyValueObservation?

    func prepare() async {
        let granted = await requestAccess()
        guard granted else {
            permissionDenied = true
            statusMessage = "Home Run Derby needs the camera to film the tee."
            return
        }
        permissionDenied = false
        configureSession()
    }

    func startRecording() throws {
        guard !movieOutput.isRecording else { return }
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("swing-\(UUID().uuidString).mov")
        if let connection = movieOutput.connection(with: .video),
           movieOutput.availableVideoCodecTypes.contains(.hevc) {
            movieOutput.setOutputSettings([AVVideoCodecKey: AVVideoCodecType.hevc], for: connection)
        }
        movieOutput.startRecording(to: url, recordingDelegate: self)
        isRecording = true
        lastClipURL = nil
    }

    func stopRecording() async throws -> URL {
        try await withCheckedThrowingContinuation { continuation in
            stopContinuation = continuation
            movieOutput.stopRecording()
        }
    }

    private func requestAccess() async -> Bool {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            return true
        case .notDetermined:
            return await AVCaptureDevice.requestAccess(for: .video)
        default:
            return false
        }
    }

    private func configureSession() {
        session.beginConfiguration()
        session.sessionPreset = .inputPriority
        session.inputs.forEach { session.removeInput($0) }
        session.outputs.forEach { session.removeOutput($0) }

        guard let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back),
              let input = try? AVCaptureDeviceInput(device: device),
              session.canAddInput(input)
        else {
            statusMessage = "The rear camera is unavailable."
            session.commitConfiguration()
            return
        }
        session.addInput(input)

        if session.canAddOutput(movieOutput) {
            session.addOutput(movieOutput)
        }

        videoOutput.alwaysDiscardsLateVideoFrames = true
        videoOutput.videoSettings = [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA]
        videoOutput.setSampleBufferDelegate(self, queue: videoQueue)
        if session.canAddOutput(videoOutput) {
            session.addOutput(videoOutput)
        }

        let chosen = bestFormat(for: device)
        do {
            try device.lockForConfiguration()
            if let chosen {
                device.activeFormat = chosen.format
                let duration = CMTime(value: 1, timescale: CMTimeScale(chosen.frameRate))
                device.activeVideoMinFrameDuration = duration
                device.activeVideoMaxFrameDuration = duration
                frameRate = chosen.frameRate
                fieldOfViewDegrees = Double(chosen.format.videoFieldOfView)
                let size = CMVideoFormatDescriptionGetDimensions(chosen.format.formatDescription)
                frameWidthPixels = Double(size.width)
                shortenExposure(on: device, format: chosen.format)
            } else {
                frameRate = 30
                fieldOfViewDegrees = Double(device.activeFormat.videoFieldOfView)
            }
            if device.isFocusModeSupported(.locked) {
                device.focusMode = .locked
            }
            device.unlockForConfiguration()
        } catch {
            statusMessage = "The camera could not lock its frame rate."
        }

        pressureObservation = device.observe(\.systemPressureState, options: [.new]) { [weak self] device, _ in
            let level = device.systemPressureState.level
            Task { @MainActor in
                self?.systemPressureElevated = level == .serious || level == .critical || level == .shutdown
            }
        }

        if frameRate >= 239 {
            statusMessage = "Filming at \(Int(frameRate)) fps."
        } else {
            statusMessage = "High frame rate is unavailable. Filming at \(Int(frameRate)) fps."
        }
        session.commitConfiguration()

        DispatchQueue.global(qos: .userInitiated).async { [session] in
            session.startRunning()
        }
    }

    private func shortenExposure(on device: AVCaptureDevice, format: AVCaptureDevice.Format) {
        let target = CMTime(value: 1, timescale: 2000)
        let duration = CMTimeMaximum(format.minExposureDuration, CMTimeMinimum(target, format.maxExposureDuration))
        let iso = min(max(device.activeFormat.minISO * 2, format.minISO), format.maxISO)
        device.setExposureModeCustom(duration: duration, iso: iso, completionHandler: nil)
    }

    private func bestFormat(for device: AVCaptureDevice) -> (format: AVCaptureDevice.Format, frameRate: Double)? {
        var best: (AVCaptureDevice.Format, Double, Int32)?
        for format in device.formats {
            let size = CMVideoFormatDescriptionGetDimensions(format.formatDescription)
            guard size.width >= 1280 else { continue }
            for range in format.videoSupportedFrameRateRanges {
                let rate = range.maxFrameRate
                let scoreWidth = size.width == 1920 ? 2 : 1
                if best == nil
                    || rate > best!.1
                    || (rate == best!.1 && scoreWidth == 2 && best!.2 != 1920) {
                    best = (format, rate, size.width)
                }
            }
        }
        guard let best else { return nil }
        return (best.0, min(best.1, 240))
    }
}

extension CameraSession: AVCaptureFileOutputRecordingDelegate {
    nonisolated func fileOutput(
        _ output: AVCaptureFileOutput,
        didFinishRecordingTo outputFileURL: URL,
        from connections: [AVCaptureConnection],
        error: Error?
    ) {
        Task { @MainActor in
            isRecording = false
            if let error {
                stopContinuation?.resume(throwing: error)
            } else {
                lastClipURL = outputFileURL
                stopContinuation?.resume(returning: outputFileURL)
            }
            stopContinuation = nil
        }
    }
}

extension CameraSession: AVCaptureVideoDataOutputSampleBufferDelegate {
    nonisolated func captureOutput(
        _ output: AVCaptureOutput,
        didOutput sampleBuffer: CMSampleBuffer,
        from connection: AVCaptureConnection
    ) {
        guard let buffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
        let time = CMSampleBufferGetPresentationTimeStamp(sampleBuffer).seconds
        Task { @MainActor in
            self.onFrame?(buffer, time)
        }
    }
}
