import SwiftUI

// Renders detected contour points as green lines + red dots on a dark background.
// Scales the point coordinates to fit the view, preserving aspect ratio.
struct ContourPreviewView: View {
    let result: ContourDetectionResult?
    let imageSize: CGSize

    var body: some View {
        ZStack {
            Color(.systemGray6)
            if let result {
                contourCanvas(result)
                badge(result)
            } else {
                Text("No contour detected")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }

    private func contourCanvas(_ result: ContourDetectionResult) -> some View {
        Canvas { ctx, size in
            guard !result.points.isEmpty else { return }

            let sx = size.width  / max(imageSize.width,  1)
            let sy = size.height / max(imageSize.height, 1)
            let s  = min(sx, sy)
            let ox = (size.width  - imageSize.width  * s) / 2
            let oy = (size.height - imageSize.height * s) / 2

            func cg(_ p: LabPoint) -> CGPoint {
                CGPoint(x: p.x * s + ox, y: p.y * s + oy)
            }

            // Outline path
            var path = Path()
            path.move(to: cg(result.points[0]))
            result.points.dropFirst().forEach { path.addLine(to: cg($0)) }
            if result.isClosed { path.closeSubpath() }

            ctx.stroke(path, with: .color(.green), style: StrokeStyle(lineWidth: 2))

            // Control points
            for p in result.points {
                let dot = CGRect(x: cg(p).x - 3, y: cg(p).y - 3, width: 6, height: 6)
                ctx.fill(Path(ellipseIn: dot), with: .color(.red))
            }
        }
    }

    private func badge(_ result: ContourDetectionResult) -> some View {
        VStack {
            Spacer()
            HStack {
                Spacer()
                Text("\(result.points.count) pts · \(result.isClosed ? "✓ closed" : "⚠ open")")
                    .font(.caption2.bold())
                    .padding(.horizontal, 6).padding(.vertical, 3)
                    .background(.black.opacity(0.55))
                    .foregroundStyle(result.isClosed ? .green : .orange)
                    .clipShape(Capsule())
                    .padding(6)
            }
        }
    }
}
