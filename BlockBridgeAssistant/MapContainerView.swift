import SwiftUI

struct MapContainerView: View {
    @ObservedObject var spawnManager: SpawnManager
    let pois: [POI]
    @Environment(\.horizontalSizeClass) private var hSizeClass

    var body: some View {
        Group {
            if hSizeClass == .compact {
                compactLayout
            } else {
                wideLayout
            }
        }
    }

    // 宽屏使用左右布局但不再用 NavigationSplitView，避免系统层级遮罩
    private var wideLayout: some View {
        HStack(spacing: 0) {
            ScrollView { spawnSelectionSection.padding().frame(maxWidth: 260, alignment: .leading) }
                .background(.thinMaterial)
            Divider()
            mapView
        }
    }

    private var compactLayout: some View {
        VStack(spacing: 0) {
            ScrollView { spawnSelectionSection.padding(.horizontal).padding(.top, 12) }
            Divider()
            mapView
        }
    }

    private var mapView: some View {
        ZoomableMapView(mapImageName: "SpaceCityMap",
                        pois: pois,
                        spawnPoints: spawnManager.allSpawns,
                        selectedSpawn: Binding(
                            get: { spawnManager.selectedOwn },
                            set: { newValue in if let v = newValue { spawnManager.selectOwn(v) } }
                        ))
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background(Color.black.opacity(0.05))
            // 取消忽略安全区，防止覆盖 TabBar
            .clipped()
    }

    private var spawnSelectionSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("出生点选择").font(.headline)
            ForEach(spawnManager.ownSpawns) { sp in
                Button { spawnManager.selectOwn(sp) } label: {
                    HStack(spacing: 8) {
                        Image(systemName: sp.systemImage).foregroundColor(sp.color)
                        Text(sp.name)
                        Spacer()
                        if spawnManager.selectedOwn == sp {
                            Image(systemName: "checkmark.circle.fill").foregroundColor(.blue)
                        }
                    }
                }
                .buttonStyle(.plain)
            }
        }
    }
}

#Preview { MapContainerView(spawnManager: SpawnManager(), pois: POIDataProvider.all()) }
