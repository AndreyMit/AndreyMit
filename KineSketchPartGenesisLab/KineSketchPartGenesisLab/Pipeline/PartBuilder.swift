import Foundation

enum PartBuildError: LocalizedError {
    case tooFewPoints(Int)
    case openContour
    case emptyGeometry

    var errorDescription: String? {
        switch self {
        case .tooFewPoints(let n): return "Only \(n) outline points — need at least 3."
        case .openContour:         return "Contour is not closed. Cannot build a Part."
        case .emptyGeometry:       return "No geometry to build from."
        }
    }
}

struct PartBuilder {

    static func build(from result: ContourDetectionResult,
                      appearance: LabPartAppearance = .default) throws -> LabPart {
        guard !result.points.isEmpty else { throw PartBuildError.emptyGeometry }
        guard result.points.count >= 3 else { throw PartBuildError.tooFewPoints(result.points.count) }
        guard result.isClosed else { throw PartBuildError.openContour }

        return LabPart(
            id: UUID(),
            geometry: LabPartGeometry(outlinePoints: result.points, holes: []),
            appearance: appearance,
            transform: .identity
        )
    }
}

// MARK: - Future integration note
// PartBuilder → future Part creation pipeline / Part factory in KineSketch.
// LabPart → future KineSketch Part model (source of truth for geometry).
// LabPartGeometry.outlinePoints → saved vector geometry of the Part.
