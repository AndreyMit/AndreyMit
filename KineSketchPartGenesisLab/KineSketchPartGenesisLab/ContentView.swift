import SwiftUI

struct ContentView: View {
    @State private var vm = LabViewModel()

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    statusBanner
                    section("① PencilKit Drawing Input") { drawingPanel }
                    section("② Processing Preview — Rendered Image") { renderedPanel }
                    section("③ Contour / Vector Preview") { contourPanel }
                    section("④ SpriteKit Part Preview") { spriteKitPanel }
                    actionButtons
                        .padding(.bottom, 32)
                }
                .padding()
            }
            .navigationTitle("Part Genesis Lab")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    // MARK: - Status

    var statusBanner: some View {
        Text(vm.statusMessage)
            .font(.caption)
            .multilineTextAlignment(.center)
            .padding(8)
            .frame(maxWidth: .infinity)
            .background(bannerColor.opacity(0.18))
            .foregroundStyle(bannerColor)
            .clipShape(RoundedRectangle(cornerRadius: 8))
    }

    var bannerColor: Color {
        switch vm.stage {
        case .partCreated: return .green
        case .error:       return .red
        case .idle:        return .secondary
        default:           return .blue
        }
    }

    // MARK: - Panels

    var drawingPanel: some View {
        GeometryReader { geo in
            PencilKitDrawingView(drawing: $vm.drawing)
                .onAppear  { vm.canvasSize = geo.size }
                .onChange(of: geo.size) { _, s in vm.canvasSize = s }
        }
        .frame(height: 260)
        .clipShape(RoundedRectangle(cornerRadius: 8))
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.gray.opacity(0.35), lineWidth: 1))
        .shadow(radius: 2)
    }

    var renderedPanel: some View {
        Group {
            if let img = vm.renderedImage {
                Image(uiImage: img)
                    .resizable()
                    .scaledToFit()
                    .frame(maxHeight: 160)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.blue.opacity(0.3), lineWidth: 1))
            } else {
                placeholder("Rendered image will appear here", height: 100)
            }
        }
    }

    var contourPanel: some View {
        ContourPreviewView(
            result: vm.contourResult,
            imageSize: vm.renderedImage.map { CGSize(width: $0.size.width, height: $0.size.height) } ?? .zero
        )
        .frame(height: 160)
    }

    var spriteKitPanel: some View {
        SpriteKitPreviewView(part: vm.part)
            .frame(height: 200)
            .shadow(radius: 3)
    }

    // MARK: - Action buttons

    var actionButtons: some View {
        VStack(spacing: 10) {
            HStack(spacing: 10) {
                btn("Render Drawing",  .blue)    { vm.renderDrawing() }
                btn("Detect Contour",  .purple, loading: vm.isProcessing) {
                    Task { await vm.detectContour() }
                }
            }
            HStack(spacing: 10) {
                btn("Create Part",     .green)   { vm.createPart() }
                btn("Reset Part",      .orange)  { vm.resetPart() }
            }
            btn("Clear", .red) { vm.clearAll() }
        }
    }

    // MARK: - Helpers

    @ViewBuilder
    private func section<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
            content()
        }
    }

    private func placeholder(_ text: String, height: CGFloat) -> some View {
        ZStack {
            Color(.systemGray6)
            Text(text).font(.caption).foregroundStyle(.tertiary)
        }
        .frame(height: height)
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }

    private func btn(_ title: String, _ color: Color,
                     loading: Bool = false,
                     action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 6) {
                if loading { ProgressView().scaleEffect(0.75).tint(.white) }
                Text(title)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 11)
            .background(loading ? color.opacity(0.6) : color)
            .foregroundStyle(.white)
            .clipShape(RoundedRectangle(cornerRadius: 8))
            .font(.subheadline.weight(.medium))
        }
        .disabled(loading)
    }
}

#Preview {
    ContentView()
}
