import SwiftUI

struct POI: Identifiable {
    let id = UUID()
    let name: String
    let coordinate: CGPoint   // 像素坐标 (以原始地图像素, 左上角为 0,0)
    let systemImage: String
    let color: Color
}

enum POIDataProvider {
    // 固定写死兴趣点（示例）后续可补充
    static func all() -> [POI] {
        return [
            POI(name: "高楼A", coordinate: CGPoint(x: 520, y: 430), systemImage: "building.2", color: .orange),
            POI(name: "补给点", coordinate: CGPoint(x: 860, y: 720), systemImage: "cross.case", color: .green),
            POI(name: "制高点", coordinate: CGPoint(x: 300, y: 260), systemImage: "scope", color: .red)
        ]
    }
}
