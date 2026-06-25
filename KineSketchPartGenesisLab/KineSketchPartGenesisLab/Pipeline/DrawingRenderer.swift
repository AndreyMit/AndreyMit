import UIKit
import PencilKit

struct DrawingRenderer {

    // PKDrawing → UIImage at native resolution.
    // The rendered rect is the drawing's own bounds (tightly cropped),
    // falling back to the full canvas rect when the drawing has no strokes.
    static func render(_ drawing: PKDrawing, in canvasRect: CGRect, scale: CGFloat = UIScreen.main.scale) -> UIImage? {
        guard !drawing.strokes.isEmpty else { return nil }

        let bounds = drawing.bounds.isNull || drawing.bounds.isEmpty
            ? canvasRect
            : drawing.bounds

        return drawing.image(from: bounds, scale: scale)
    }
}

// MARK: - Future integration note
// DrawingRenderer → future Sketch processing service in KineSketch.
// It converts a PKDrawing into a UIImage for downstream Vision processing.
// The UIImage itself is a temporary processing artifact and is never persisted.
