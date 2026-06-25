import SwiftUI
import PencilKit
import Observation

// Pipeline stages drive the UI state machine.
enum PipelineStage: Equatable {
    case idle
    case drawing
    case rendered
    case contoursDetected
    case partCreated
    case error(String)

    static func == (lhs: PipelineStage, rhs: PipelineStage) -> Bool {
        switch (lhs, rhs) {
        case (.idle, .idle), (.drawing, .drawing),
             (.rendered, .rendered), (.contoursDetected, .contoursDetected),
             (.partCreated, .partCreated): return true
        case (.error(let a), .error(let b)): return a == b
        default: return false
        }
    }
}

@Observable
final class LabViewModel {

    // MARK: - Pipeline state (source of truth)
    var drawing      = PKDrawing()
    var renderedImage: UIImage?
    var contourResult: ContourDetectionResult?
    var part: LabPart?

    var stage: PipelineStage = .idle
    var statusMessage = "Draw a closed shape with Apple Pencil or finger, then tap Render Drawing."
    var isProcessing  = false

    // Reported canvas size, set by the drawing view via GeometryReader.
    var canvasSize: CGSize = CGSize(width: 300, height: 250)

    // MARK: - Actions

    func clearAll() {
        drawing       = PKDrawing()
        renderedImage  = nil
        contourResult  = nil
        part           = nil
        stage          = .idle
        statusMessage  = "Cleared. Draw a new closed shape."
    }

    func renderDrawing() {
        guard !drawing.strokes.isEmpty else {
            statusMessage = "Nothing to render — draw a shape first."
            return
        }
        let bounds = CGRect(origin: .zero, size: canvasSize)
        if let img = DrawingRenderer.render(drawing, in: bounds) {
            renderedImage = img
            contourResult  = nil
            part           = nil
            stage          = .rendered
            statusMessage  = "Rendered (\(Int(img.size.width))×\(Int(img.size.height)) px). Tap Detect Contour."
        } else {
            stage         = .error("Render failed")
            statusMessage = "Render produced no image."
        }
    }

    func detectContour() async {
        guard let img = renderedImage else {
            await updateStatus("Render the drawing first.", stage: stage)
            return
        }
        await MainActor.run { isProcessing = true }
        do {
            let result = try await ContourDetector.detect(in: img)
            await MainActor.run {
                self.contourResult = result
                self.part          = nil
                self.stage         = .contoursDetected
                self.statusMessage = result.debugInfo
                self.isProcessing  = false
            }
        } catch {
            let msg = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
            await MainActor.run {
                self.stage        = .error(msg)
                self.statusMessage = msg
                self.isProcessing  = false
            }
        }
    }

    func createPart() {
        guard let result = contourResult else {
            statusMessage = "Detect contour first."
            return
        }
        do {
            let newPart   = try PartBuilder.build(from: result)
            part          = newPart
            stage         = .partCreated
            statusMessage = "LabPart created · \(newPart.geometry.outlinePoints.count) outline points."
        } catch {
            let msg = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
            stage         = .error(msg)
            statusMessage = msg
        }
    }

    func resetPart() {
        part          = nil
        stage         = contourResult != nil ? .contoursDetected : (renderedImage != nil ? .rendered : .idle)
        statusMessage = "Part cleared. Tap Create Part to rebuild from existing contour."
    }

    // MARK: - Private

    @MainActor
    private func updateStatus(_ msg: String, stage: PipelineStage) {
        self.statusMessage = msg
        self.stage         = stage
    }
}
