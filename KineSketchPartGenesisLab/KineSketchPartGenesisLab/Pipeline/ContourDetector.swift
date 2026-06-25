import UIKit
import Vision

struct ContourDetectionResult {
    let points: [LabPoint]
    let isClosed: Bool
    let contourCount: Int
    let debugInfo: String
}

enum ContourDetectionError: LocalizedError {
    case noImageProvided
    case noContoursFound
    case openContourDetected
    case tooFewPoints(Int)
    case processingFailed(String)

    var errorDescription: String? {
        switch self {
        case .noImageProvided:           return "No image provided to contour detector."
        case .noContoursFound:           return "No contours found. Draw a bolder closed shape."
        case .openContourDetected:       return "Open line detected. Close the shape to create a Part."
        case .tooFewPoints(let n):       return "Contour has only \(n) points — too few for a valid Part."
        case .processingFailed(let msg): return "Vision error: \(msg)"
        }
    }
}

struct ContourDetector {

    // Runs VNDetectContoursRequest on the given image.
    // Returns the dominant (outermost, largest) closed contour.
    static func detect(in image: UIImage) async throws -> ContourDetectionResult {
        guard let cgImage = image.cgImage else {
            throw ContourDetectionError.noImageProvided
        }

        return try await withCheckedThrowingContinuation { continuation in
            let request = VNDetectContoursRequest { req, error in
                if let error {
                    continuation.resume(throwing: ContourDetectionError.processingFailed(error.localizedDescription))
                    return
                }
                guard let observations = req.results as? [VNContoursObservation],
                      let obs = observations.first else {
                    continuation.resume(throwing: ContourDetectionError.noContoursFound)
                    return
                }
                do {
                    let result = try Self.processObservation(obs,
                                                             imageSize: CGSize(width: cgImage.width,
                                                                               height: cgImage.height))
                    continuation.resume(returning: result)
                } catch {
                    continuation.resume(throwing: error)
                }
            }
            request.detectsDarkOnLight = true
            request.contrastAdjustment = 2.0

            let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
            do {
                try handler.perform([request])
            } catch {
                continuation.resume(throwing: ContourDetectionError.processingFailed(error.localizedDescription))
            }
        }
    }

    // MARK: - Private helpers

    private static func processObservation(_ obs: VNContoursObservation,
                                           imageSize: CGSize) throws -> ContourDetectionResult {
        let topCount = obs.topLevelContourCount
        guard topCount > 0 else { throw ContourDetectionError.noContoursFound }

        // Pick largest top-level contour by point count as the dominant shape.
        var bestContour: VNContour?
        var bestCount = 0
        for i in 0..<topCount {
            if let c = try? obs.contour(at: i), c.pointCount > bestCount {
                bestCount = c.pointCount
                bestContour = c
            }
        }

        guard let contour = bestContour else { throw ContourDetectionError.noContoursFound }

        let normalizedPts = contour.normalizedPoints
        guard normalizedPts.count >= 3 else {
            throw ContourDetectionError.tooFewPoints(normalizedPts.count)
        }

        // Vision coordinates: origin bottom-left, values 0…1.
        // Convert to image-space (origin top-left) pixels.
        let raw = normalizedPts.map { p in
            LabPoint(x: Double(p.x) * Double(imageSize.width),
                     y: Double(1.0 - p.y) * Double(imageSize.height))
        }

        let simplified = douglasPeucker(points: raw, epsilon: 2.5)
        let closed = isClosed(simplified)

        if !closed && simplified.count < 5 {
            throw ContourDetectionError.openContourDetected
        }

        let debug = "Top contours: \(topCount) · simplified pts: \(simplified.count) · closed: \(closed)"
        return ContourDetectionResult(points: simplified,
                                      isClosed: closed,
                                      contourCount: topCount,
                                      debugInfo: debug)
    }

    private static func isClosed(_ points: [LabPoint]) -> Bool {
        guard let a = points.first, let b = points.last else { return false }
        let dx = a.x - b.x
        let dy = a.y - b.y
        return sqrt(dx * dx + dy * dy) < 12.0
    }

    // MARK: - Douglas-Peucker polyline simplification

    static func douglasPeucker(points: [LabPoint], epsilon: Double) -> [LabPoint] {
        guard points.count > 2 else { return points }

        var maxDist = 0.0
        var maxIdx  = 0
        let first = points[0]
        let last  = points[points.count - 1]

        for i in 1..<(points.count - 1) {
            let d = perpendicularDistance(points[i], from: first, to: last)
            if d > maxDist { maxDist = d; maxIdx = i }
        }

        if maxDist > epsilon {
            let left  = douglasPeucker(points: Array(points[0...maxIdx]),          epsilon: epsilon)
            let right = douglasPeucker(points: Array(points[maxIdx...]),            epsilon: epsilon)
            return Array(left.dropLast()) + right
        }
        return [first, last]
    }

    private static func perpendicularDistance(_ p: LabPoint,
                                              from a: LabPoint, to b: LabPoint) -> Double {
        let dx = b.x - a.x; let dy = b.y - a.y
        guard dx != 0 || dy != 0 else {
            return sqrt((p.x-a.x)*(p.x-a.x) + (p.y-a.y)*(p.y-a.y))
        }
        let t = ((p.x-a.x)*dx + (p.y-a.y)*dy) / (dx*dx + dy*dy)
        return sqrt((p.x - (a.x+t*dx))*(p.x - (a.x+t*dx)) +
                    (p.y - (a.y+t*dy))*(p.y - (a.y+t*dy)))
    }
}

// MARK: - Future integration note
// ContourDetector → future Part creation pipeline in KineSketch.
// Vision results and intermediate UIImages are processing artifacts only — not persisted.
