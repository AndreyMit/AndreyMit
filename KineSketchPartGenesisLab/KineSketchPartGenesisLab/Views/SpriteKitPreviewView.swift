import SwiftUI
import SpriteKit

// Wraps PartPreviewScene inside a SpriteView.
// The scene is re-created each time the part's identity changes (.id modifier).
struct SpriteKitPreviewView: View {
    let part: LabPart?

    var body: some View {
        Group {
            if let part {
                SpriteView(scene: makeScene(part))
                    .id(part.id)
            } else {
                ZStack {
                    Color(white: 0.12)
                    Text("SpriteKit preview will appear here")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }

    private func makeScene(_ part: LabPart) -> PartPreviewScene {
        let scene = PartPreviewScene(part: part)
        scene.scaleMode = .resizeFill
        return scene
    }
}

// MARK: - Future integration note
// SpriteKitPreviewView → future Board Mode runtime preview layer in KineSketch.
// SKShapeNode generation inside PartPreviewScene → future PartNode rendering logic.
// LabPart remains the source of truth; SpriteKit is only a display representation.
