import SwiftUI
import Combine

// 出生点类型
enum SpawnCategory: String, CaseIterable, Identifiable {
    case own = "自身"
    case enemyKnown = "已知他队"
    case enemyPredicted = "推测"
    var id: String { rawValue }
}

struct SpawnPoint: Identifiable, Hashable {
    let id = UUID()
    let name: String
    var coordinate: CGPoint      // 地图像素坐标
    let category: SpawnCategory
    // dot.scope 在部分系统版本不存在，改用 target 作为统一符号
    var systemImage: String { "target" }
    var color: Color {
        switch category {
        case .own: return .blue
        case .enemyKnown: return .red
        case .enemyPredicted: return .yellow
        }
    }
}

// 管理出生点选择与推演
class SpawnManager: ObservableObject {
    @Published private(set) var allSpawns: [SpawnPoint] = []

    // 选择
    @Published var selectedOwn: SpawnPoint? = nil
    @Published var selectedEnemyKnown: Set<SpawnPoint> = []
    @Published var predictedEnemySpawns: [SpawnPoint] = []

    init() { fillInitialSpawns() }

    private func fillInitialSpawns() {
        // 按照你提供的坐标（全部暂归类为自身候选，后续可再区分类别）
        allSpawns = [
            SpawnPoint(name: "西区宿舍", coordinate: CGPoint(x: 110, y: 158), category: .own),
            SpawnPoint(name: "西区大门", coordinate: CGPoint(x: 117, y: 437), category: .own),
            SpawnPoint(name: "中控楼", coordinate: CGPoint(x: 468, y: 63), category: .own),
            SpawnPoint(name: "二员", coordinate: CGPoint(x: 691, y: 229), category: .own),
            SpawnPoint(name: "牢三", coordinate: CGPoint(x: 874, y: 590), category: .own),
            SpawnPoint(name: "牢二", coordinate: CGPoint(x: 940, y: 260), category: .own),
            SpawnPoint(name: "牢大", coordinate: CGPoint(x: 840, y: 52), category: .own),
            SpawnPoint(name: "堵桥一号位", coordinate: CGPoint(x: 376, y: 917), category: .own)
        ]
    }

    // 用户选定自身出生点
    func selectOwn(_ spawn: SpawnPoint) { selectedOwn = spawn; recomputePredicted() }

    // 切换敌方已知出生点
    func toggleEnemyKnown(_ spawn: SpawnPoint) {
        if selectedEnemyKnown.contains(spawn) { selectedEnemyKnown.remove(spawn) } else { selectedEnemyKnown.insert(spawn) }
        recomputePredicted()
    }

    // 推演逻辑占位：未来根据 selectedOwn / selectedEnemyKnown 生成 predictedEnemySpawns
    private func recomputePredicted() {
        // 占位逻辑：当前清空或简单示例。后续你可在此实现真实推演算法。
        predictedEnemySpawns = []
    }

    // 方便 UI 聚合显示
    var ownSpawns: [SpawnPoint] { allSpawns.filter { $0.category == .own } }
    var enemySpawns: [SpawnPoint] { allSpawns.filter { $0.category == .enemyKnown } }
}
