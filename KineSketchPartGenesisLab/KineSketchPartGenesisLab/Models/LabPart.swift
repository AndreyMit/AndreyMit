import Foundation

struct LabPart: Identifiable, Codable {
    var id: UUID
    var geometry: LabPartGeometry
    var appearance: LabPartAppearance
    var transform: LabTransform2D
}

struct LabPartGeometry: Codable {
    var outlinePoints: [LabPoint]
    var holes: [[LabPoint]]
}

struct LabPoint: Codable {
    var x: Double
    var y: Double
}

struct LabPartAppearance: Codable {
    var fillRed: Double
    var fillGreen: Double
    var fillBlue: Double
    var fillAlpha: Double
    var usesRasterFill: Bool
}

struct LabTransform2D: Codable {
    var x: Double
    var y: Double
    var rotation: Double
    var scale: Double
}

extension LabPartAppearance {
    static let `default` = LabPartAppearance(
        fillRed: 0.3,
        fillGreen: 0.6,
        fillBlue: 1.0,
        fillAlpha: 0.85,
        usesRasterFill: false
    )
}

extension LabTransform2D {
    static let identity = LabTransform2D(x: 0, y: 0, rotation: 0, scale: 1)
}
