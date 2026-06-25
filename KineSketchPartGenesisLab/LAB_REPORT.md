# KineSketch Part Genesis Lab — Final Report

## What the lab tests

Visual Source (PencilKit drawing)
→ Apple-native rendering (PKDrawing.image)
→ Vision contour detection (VNDetectContoursRequest)
→ Douglas-Peucker simplification
→ LabPart model (source of truth)
→ SpriteKit SKShapeNode preview

---

## 1. What works

| Element | Status |
|---|---|
| PencilKit canvas (PKCanvasView, any-input policy) | ✅ implemented |
| DrawingRenderer: PKDrawing → UIImage | ✅ implemented |
| ContourDetector: UIImage → VNContoursObservation → [LabPoint] | ✅ implemented |
| Douglas-Peucker simplification | ✅ implemented |
| PartBuilder: ContourDetectionResult → LabPart | ✅ implemented |
| LabPart / LabPartGeometry / LabPoint / LabPartAppearance / LabTransform2D models | ✅ implemented, Codable |
| PartPreviewScene: LabPartGeometry.outlinePoints → CGPath → SKShapeNode | ✅ implemented |
| SpriteKitPreviewView wrapping PartPreviewScene | ✅ implemented |
| ContourPreviewView: vector point overlay on Canvas | ✅ implemented |
| 4-panel scroll UI with all pipeline stages visible | ✅ implemented |
| All 5 action buttons: Clear, Render Drawing, Detect Contour, Create Part, Reset Part | ✅ implemented |
| Status banner reflecting pipeline stage | ✅ implemented |
| Raster image input architecture (hook-ready DrawingRenderer replacement) | ✅ architected |

---

## 2. What is placeholder / partial

| Element | Note |
|---|---|
| Raster image input | Architecture is ready (DrawingRenderer is a pure static function easily replaced); no UI picker implemented yet |
| Vector image (SVG) input | Mentioned as future work only; not implemented |
| Hole detection in LabPartGeometry.holes | Array is in the model; VNContour child-contour parsing not wired up |
| LabPartAppearance.usesRasterFill | Field exists in model; raster texture fill not implemented |
| LabTransform2D (x, y, rotation, scale) | Present in model; not applied in SpriteKit scene (identity only) — left for future animation testing |
| Confidence threshold gating | VNContour.confidence is read but not used to reject low-confidence results |

---

## 3. What failed / known issues

| Issue | Details |
|---|---|
| VNDetectContoursRequest on white canvas with very thin pen strokes | Vision may return 0 contours if pen width is too small; workaround: use a bold stroke and the Render Drawing step first. `contrastAdjustment = 2.0` helps. |
| Open polyline detection is approximate | `isClosed` checks distance between first and last point (< 12 px); fine-grained closure classification is heuristic only. |
| Multi-stroke ambiguity reports one dominant contour | Multi-stroke drawings with no single large closed contour return "no contours" rather than a meaningful error; the `contourCount` field is available for richer diagnostics. |
| Simulator PencilKit input | Works (drawingPolicy = .anyInput), but Vision rendering may differ on device due to screen scale. |

---

## 4. What should be tested next

1. **Closed hand-drawn shape** — draw a bold closed oval/rectangle, tap Render → Detect Contour → Create Part → confirm SKShapeNode appears.
2. **Open line** — draw a single stroke without closing; tap Render → Detect Contour; expect error message "Open line detected."
3. **Multiple disconnected strokes** — draw 2–3 separate blobs; Detect Contour should pick the largest closed one.
4. **Clear canvas** — after a full run, tap Clear; confirm all 4 panels reset to empty state.
5. **Raster image input path** — extend DrawingRenderer to accept a UIImage from PHPickerViewController; pipe it directly into ContourDetector.detect(in:).

---

## 5. Files → future KineSketch mapping

| Lab file | Future KineSketch destination |
|---|---|
| `Models/LabPart.swift` | → `Part` model (core data model) |
| `LabPartGeometry.outlinePoints` | → Persisted vector geometry of the Part (e.g. `PartShape.points`) |
| `LabPartGeometry.holes` | → Interior cutout geometry layer |
| `LabPartAppearance` | → Appearance / fill / texture layer |
| `LabTransform2D` | → Part transform (position, rotation, scale on the Board) |
| `Pipeline/DrawingRenderer.swift` | → Sketch processing service (converts user drawing to bitmap for processing) |
| `Pipeline/ContourDetector.swift` | → Part creation pipeline / Vision processing service |
| `Pipeline/PartBuilder.swift` | → Part factory / Part creation service |
| `Views/PencilKitDrawingView.swift` | → Sketch Mode input view |
| `SpriteKit/PartPreviewScene.swift` | → PartNode rendering logic (Board Mode) |
| `Views/SpriteKitPreviewView.swift` | → Board Mode runtime preview layer |
| `LabViewModel.swift` | → Part creation coordinator / use-case layer |

---

## 6. What should NOT be transferred into KineSketch

| Lab element | Reason |
|---|---|
| Intermediate `UIImage` from DrawingRenderer | Processing artifact only; never persisted |
| `VNContoursObservation` / Vision intermediate results | Processing artifact only; never persisted |
| `ContourDetectionResult` struct | Internal pipeline DTO; KineSketch should use its own richer Part creation request/response types |
| `PartPreviewScene`'s idle rotation animation | Lab debug aid; not part of KineSketch physics |
| `DEBUG` mode `contrastAdjustment = 2.0` constant | Should be tuned per device/lighting in production |
| `LAB_REPORT.md` (this file) | Lab documentation only |
| Hardcoded `LabPartAppearance.default` blue colour | Replace with user-selected appearance in KineSketch |

---

## Architecture summary

```
PKDrawing                       (PencilKit input — future: Sketch Mode)
   │
   ▼  DrawingRenderer.render()
UIImage  ─────────────────────── temporary, not persisted
   │
   ▼  ContourDetector.detect()   (Vision, async)
ContourDetectionResult           temporary, not persisted
   │
   ▼  PartBuilder.build()
LabPart ◄────────────────────── SOURCE OF TRUTH (future: KineSketch Part model)
   │  geometry.outlinePoints     persisted vector geometry
   │
   ▼  PartPreviewScene.buildPath()
CGPath → SKShapeNode             display layer only (future: PartNode in Board Mode)
```

The key architectural finding: **the pipeline cleanly separates the processing
artifacts (UIImage, Vision results) from the persisted model (LabPart/LabPartGeometry).**
SpriteKit is a pure display consumer of that model, not a storage layer.
