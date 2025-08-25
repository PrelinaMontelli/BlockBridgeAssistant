//
//  AppIntent.swift
//  BBA
//
//  Created by Prelina  on 2025/8/25.
//

import WidgetKit
import AppIntents
#if canImport(ActivityKit)
import ActivityKit
#endif

struct ConfigurationAppIntent: WidgetConfigurationIntent {
    static var title: LocalizedStringResource { "Configuration" }
    static var description: IntentDescription { "This is an example widget." }

    // An example configurable parameter.
    @Parameter(title: "这个小工具没啥可设置的", default: "😃")
    var favoriteEmoji: String
}

// 启动计时（等同于 App 内“落地开始”）
struct StartGameTimerIntent: AppIntent {
    static var title: LocalizedStringResource = "堵桥来"
    static var description: IntentDescription = "开始一局倒计时"
    static var openAppWhenRun: Bool = false

    func perform() async throws -> some IntentResult {
        #if canImport(ActivityKit)
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return .result() }
        // 若已有活动则不重复创建
        if Activity<GameTimerAttributes>.activities.isEmpty {
            let now = Date()
            let total: TimeInterval = 30*60
            let attributes = GameTimerAttributes(title: "倒计时")
            let content = GameTimerAttributes.ContentState(
                phase: .running,
                mainEndDate: now.addingTimeInterval(total),
                ascendEndDate: now.addingTimeInterval(total - 12*60),
                extractEndDate: now.addingTimeInterval(total - 5*60),
                remindAscend: false,
                remindExtract: false
            )
            _ = try? Activity.request(attributes: attributes, content: .init(state: content, staleDate: nil))
        }
        #endif
        // 刷新小组件
        WidgetCenter.shared.reloadAllTimelines()
        return .result()
    }
}
