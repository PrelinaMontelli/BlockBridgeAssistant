import SwiftUI

struct ZoomableMapView: View {
    let mapImageName: String
    let pois: [POI]
    var spawnPoints: [SpawnPoint] = []
    @Binding var selectedSpawn: SpawnPoint?

    // 地图原始尺寸（需与实际图片像素一致）
    // 暂时运行时读取一次
    @State private var imageSize: CGSize = .zero

    @State private var scale: CGFloat = 1.0
    @State private var lastScale: CGFloat = 1.0
    @State private var offset: CGSize = .zero
    @State private var lastDrag: CGSize = .zero

    // 点击调试
    @State private var tappedPoint: CGPoint? = nil

    private let minScale: CGFloat = 0.4
    private let maxScale: CGFloat = 3.0

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .topLeading) {
                if let uiImage = UIImage(named: mapImageName) {
                    let intrinsic = CGSize(width: uiImage.size.width, height: uiImage.size.height)
                    // 底图 + POI 放同一个容器中统一缩放 & 平移
                    ZStack(alignment: .topLeading) {
                        Image(uiImage: uiImage)
                            .resizable()
                            .interpolation(.high)
                            .frame(width: intrinsic.width, height: intrinsic.height)
                        poiLayer(intrinsic: intrinsic)
                        spawnLayer()
                    }
                    .frame(width: intrinsic.width, height: intrinsic.height)
                    .onAppear { if imageSize == .zero { imageSize = intrinsic } }
                    .onChange(of: imageSize) { _ in configureInitialFit(container: geo.size) }
                    .scaleEffect(scale, anchor: .topLeading)
                    .offset(offset)
                    .gesture(dragGesture())
                    .gesture(magnificationGesture())
                    .clipped()
                    .contentShape(Rectangle())
                    .onTapGesture(coordinateSpace: .local) { location in
                        let pixelPoint = screenPointToPixel(location: location, in: geo.size)
                        tappedPoint = pixelPoint
                    }
                    .overlay(debugLayer())
                } else {
                    VStack(spacing: 8) {
                        Text("无法加载地图图片: \(mapImageName)")
                            .foregroundStyle(.red)
                        Text("请确认 SpaceCityMap.png 已加入 Target Membership")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
            .background(Color.black.opacity(0.08))
        }
    }

    // MARK: - POI 图层（与底图同一坐标系，直接使用像素坐标）
    @ViewBuilder
    private func poiLayer(intrinsic: CGSize) -> some View {
        ForEach(pois) { poi in
            VStack(spacing: 2) {
                Image(systemName: poi.systemImage)
                    .font(.system(size: 20, weight: .bold))
                    .foregroundStyle(poi.color)
                    .padding(4)
                    .background(.ultraThinMaterial, in: Circle())
                Text(poi.name)
                    .font(.caption2)
                    .padding(.horizontal, 4)
                    .padding(.vertical, 2)
                    .background(Color.black.opacity(0.55), in: Capsule())
                    .foregroundColor(.white)
            }
            .position(x: poi.coordinate.x, y: poi.coordinate.y)
        }
    }

    // 出生点层
    @ViewBuilder
    private func spawnLayer() -> some View {
        ForEach(spawnPoints) { sp in
            ZStack(alignment: .bottomTrailing) {
                Image(systemName: sp.systemImage)
                    .font(.system(size: 24, weight: .bold))
                    .foregroundStyle(sp.color)
                    .padding(6)
                    .background(.thinMaterial, in: Circle())
                    .onTapGesture { selectedSpawn = sp }
                if selectedSpawn?.id == sp.id {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 16))
                        .symbolRenderingMode(.multicolor)
                        .background(Color.clear)
                        .offset(x: 4, y: 4)
                }
            }
            .position(x: sp.coordinate.x, y: sp.coordinate.y)
            .zIndex(5) // 使出生点在 POI 之上
            // .border(Color.yellow) // 调试时可打开，查看位置框
        }
    }

    private func debugLayer() -> some View {
        Group {
            if let tapped = tappedPoint {
                let screen = pixelToScreen(tapped)
                VStack(alignment: .leading, spacing: 4) {
                    Text(String(format: "像素: %.0f, %.0f", tapped.x, tapped.y))
                    Text(String(format: "缩放: %.2f", scale))
                }
                .font(.caption2)
                .padding(6)
                .background(.black.opacity(0.5), in: RoundedRectangle(cornerRadius: 6))
                .foregroundColor(.white)
                .position(x: screen.x + 80, y: screen.y - 20)
            }
        }
    }

    // MARK: - 手势
    private func magnificationGesture() -> some Gesture {
        MagnificationGesture()
            .onChanged { value in
                let newScale = lastScale * value
                scale = max(minScale, min(maxScale, newScale))
            }
            .onEnded { _ in lastScale = scale }
    }

    private func dragGesture() -> some Gesture {
        DragGesture()
            .onChanged { value in
                let t = value.translation
                offset = CGSize(width: lastDrag.width + t.width, height: lastDrag.height + t.height)
            }
            .onEnded { _ in lastDrag = offset }
    }

    // MARK: - 坐标转换
    private func pixelToScreen(_ pixel: CGPoint) -> CGPoint {
        CGPoint(x: pixel.x * scale + offset.width, y: pixel.y * scale + offset.height)
    }

    private func screenPointToPixel(location: CGPoint, in container: CGSize) -> CGPoint {
        CGPoint(x: (location.x - offset.width) / scale, y: (location.y - offset.height) / scale)
    }

    private func configureInitialFit(container: CGSize) {
        guard imageSize != .zero else { return }
        // 仅在初次或当前 scale 仍为初始值时设置，以防用户已经操作
        if lastScale == 1.0 && scale == 1.0 {
            let scaleX = container.width / imageSize.width
            let scaleY = container.height / imageSize.height
            let fit = min(scaleX, scaleY)
            scale = fit
            lastScale = fit
            offset = .zero
            lastDrag = .zero
        }
    }
}

#Preview {
    ZoomableMapView(mapImageName: "SpaceCityMap", pois: POIDataProvider.all(), spawnPoints: [], selectedSpawn: .constant(nil))
}
