import SwiftUI
import PencilKit

// UIViewRepresentable wrapper around PKCanvasView.
// Accepts any input (Pencil or finger) so the lab works on simulator with touch/mouse.
struct PencilKitDrawingView: UIViewRepresentable {
    @Binding var drawing: PKDrawing

    func makeUIView(context: Context) -> PKCanvasView {
        let canvas = PKCanvasView()
        canvas.drawing          = drawing
        canvas.tool             = PKInkingTool(.pen, color: .black, width: 6)
        canvas.backgroundColor  = .white
        canvas.drawingPolicy    = .anyInput
        canvas.delegate         = context.coordinator
        return canvas
    }

    func updateUIView(_ uiView: PKCanvasView, context: Context) {
        if uiView.drawing != drawing {
            uiView.drawing = drawing
        }
    }

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    final class Coordinator: NSObject, PKCanvasViewDelegate {
        var parent: PencilKitDrawingView
        init(_ parent: PencilKitDrawingView) { self.parent = parent }

        func canvasViewDrawingDidChange(_ canvasView: PKCanvasView) {
            parent.drawing = canvasView.drawing
        }
    }
}

// MARK: - Future integration note
// PencilKitDrawingView → future Sketch Mode input view in KineSketch.
// The PKDrawing it produces feeds directly into DrawingRenderer.
