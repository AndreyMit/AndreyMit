import SpriteKit

// SKScene that visualises one LabPart as an SKShapeNode.
// The node is built from LabPartGeometry.outlinePoints → CGPath → SKShapeNode.
// This is a preview / runtime representation only; LabPart is the source of truth.
final class PartPreviewScene: SKScene {

    private let part: LabPart

    init(part: LabPart) {
        self.part = part
        super.init(size: CGSize(width: 300, height: 200))
        backgroundColor = UIColor(white: 0.12, alpha: 1)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("unused") }

    override func didMove(to view: SKView) {
        super.didMove(to: view)
        addPartNode()
    }

    // MARK: - Private

    private func addPartNode() {
        let path = buildPath(from: part.geometry)
        let node = SKShapeNode(path: path)

        let a = part.appearance
        node.fillColor = UIColor(red: a.fillRed, green: a.fillGreen,
                                 blue: a.fillBlue, alpha: a.fillAlpha)
        node.strokeColor = UIColor(red: a.fillRed * 0.65, green: a.fillGreen * 0.65,
                                   blue: a.fillBlue * 0.65, alpha: 1.0)
        node.lineWidth = 2

        // Place shape at the centre of the scene.
        node.position = CGPoint(x: size.width / 2, y: size.height / 2)
        addChild(node)

        // Subtle idle rotation so we can confirm the SKNode is live.
        let spin = SKAction.repeatForever(SKAction.rotate(byAngle: .pi * 2, duration: 8))
        node.run(spin)
    }

    // Converts LabPartGeometry → CGPath, centred on origin.
    // Y-axis is flipped because Vision/UIKit use top-left origin,
    // SpriteKit uses bottom-left.
    private func buildPath(from geometry: LabPartGeometry) -> CGPath {
        let pts = geometry.outlinePoints
        guard !pts.isEmpty else { return CGPath(rect: .zero, transform: nil) }

        let cx = pts.map(\.x).reduce(0, +) / Double(pts.count)
        let cy = pts.map(\.y).reduce(0, +) / Double(pts.count)

        // Find bounding box to scale shape to fit inside scene.
        let minX = pts.map(\.x).min()!; let maxX = pts.map(\.x).max()!
        let minY = pts.map(\.y).min()!; let maxY = pts.map(\.y).max()!
        let w = maxX - minX; let h = maxY - minY
        let maxDim = max(w, h, 1)
        let fitScale = min(Double(size.width), Double(size.height)) * 0.7 / maxDim

        let path = CGMutablePath()
        path.move(to: CGPoint(x: (pts[0].x - cx) * fitScale,
                              y: -(pts[0].y - cy) * fitScale))
        for p in pts.dropFirst() {
            path.addLine(to: CGPoint(x: (p.x - cx) * fitScale,
                                     y: -(p.y - cy) * fitScale))
        }
        path.closeSubpath()
        return path
    }
}
