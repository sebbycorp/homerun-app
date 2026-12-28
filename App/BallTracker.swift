import CoreVideo
import DerbyCore
import Foundation

/// Finds a pale, round baseball. Brightest-pixel tracking fails on a bright sky or wall,
/// so this looks for a blob whose size matches the expected ball.
enum BallTracker {
    struct Blob: Equatable {
        var x: Double
        var y: Double
        var diameterPixels: Double
    }

    static func findBall(
        in buffer: CVPixelBuffer,
        expectedDiameterPixels: Double?,
        near: (x: Double, y: Double)?
    ) -> Blob? {
        CVPixelBufferLockBaseAddress(buffer, .readOnly)
        defer { CVPixelBufferUnlockBaseAddress(buffer, .readOnly) }
        guard let base = CVPixelBufferGetBaseAddress(buffer) else { return nil }

        let width = CVPixelBufferGetWidth(buffer)
        let height = CVPixelBufferGetHeight(buffer)
        let stride = CVPixelBufferGetBytesPerRow(buffer)
        let pixels = base.assumingMemoryBound(to: UInt8.self)
        let step = 3

        var mask = [UInt8](repeating: 0, count: width * height)
        for y in Swift.stride(from: 0, to: height, by: step) {
            for x in Swift.stride(from: 0, to: width, by: step) {
                let offset = y * stride + x * 4
                let blue = Int(pixels[offset])
                let green = Int(pixels[offset + 1])
                let red = Int(pixels[offset + 2])
                let maxC = max(red, green, blue)
                let minC = min(red, green, blue)
                let luminance = (red + green + blue) / 3
                if luminance > 165, maxC - minC < 55 {
                    mask[y * width + x] = 1
                }
            }
        }

        var best: Blob?
        var bestScore = 0.0
        var visited = [Bool](repeating: false, count: width * height)
        let searchRadius = expectedDiameterPixels.map { max($0 * 3, 40) }

        for y in Swift.stride(from: 0, to: height, by: step) {
            for x in Swift.stride(from: 0, to: width, by: step) {
                let index = y * width + x
                guard mask[index] == 1, !visited[index] else { continue }
                if let near, let searchRadius {
                    let distance = hypot(Double(x) - near.x, Double(y) - near.y)
                    if distance > searchRadius { continue }
                }
                let blob = flood(mask: mask, visited: &visited, width: width, height: height, startX: x, startY: y, step: step)
                guard blob.diameterPixels >= 6 else { continue }
                var score = blob.diameterPixels
                if let expectedDiameterPixels, expectedDiameterPixels > 0 {
                    let ratio = blob.diameterPixels / expectedDiameterPixels
                    if ratio < 0.45 || ratio > 2.2 { continue }
                    score = 1 / (abs(ratio - 1) + 0.05)
                }
                if score > bestScore {
                    bestScore = score
                    best = blob
                }
            }
        }
        return best
    }

    static func samples(from blobs: [(time: Double, blob: Blob)]) -> [BallSample] {
        blobs.map { BallSample(timeSeconds: $0.time, xPixels: $0.blob.x, yPixels: $0.blob.y) }
    }

    private static func flood(
        mask: [UInt8],
        visited: inout [Bool],
        width: Int,
        height: Int,
        startX: Int,
        startY: Int,
        step: Int
    ) -> Blob {
        var stack = [(startX, startY)]
        var count = 0
        var sumX = 0
        var sumY = 0
        var minX = startX
        var maxX = startX
        var minY = startY
        var maxY = startY

        while let (x, y) = stack.popLast() {
            guard x >= 0, y >= 0, x < width, y < height else { continue }
            let index = y * width + x
            guard !visited[index], mask[index] == 1 else { continue }
            visited[index] = true
            count += 1
            sumX += x
            sumY += y
            minX = min(minX, x)
            maxX = max(maxX, x)
            minY = min(minY, y)
            maxY = max(maxY, y)
            stack.append((x + step, y))
            stack.append((x - step, y))
            stack.append((x, y + step))
            stack.append((x, y - step))
        }

        let diameter = Double(max(maxX - minX, maxY - minY) + step)
        let cx = count > 0 ? Double(sumX) / Double(count) : Double(startX)
        let cy = count > 0 ? Double(sumY) / Double(count) : Double(startY)
        return Blob(x: cx, y: cy, diameterPixels: diameter)
    }
}
