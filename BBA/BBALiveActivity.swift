//
//  BBALiveActivity.swift
//  BBA
//
//  Created by Prelina  on 2025/8/25.
//

import ActivityKit
import WidgetKit
import SwiftUI

struct BBALiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: GameTimerAttributes.self) { context in
            // Lock screen / banner UI
            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 4) {
                    Label("本局剩余倒计时", systemImage: "timer")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text(phaseLabel(context.state.phase))
                        .font(.caption2)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Capsule().fill(Color.accentColor.opacity(0.15)))
                        .foregroundStyle(Color.accentColor)
                }

                Text(timerInterval: Date.now...context.state.mainEndDate, countsDown: true)
                    .font(.system(size: 36, weight: .bold, design: .monospaced))
                    .foregroundStyle(.primary)

                VStack(spacing: 8) {
                    HStack(spacing: 8) {
                        Label("飞升 剩余", systemImage: "arrow.up")
                        Spacer(minLength: 12)
                        timerPill(to: context.state.ascendEndDate)
                    }
                    HStack(spacing: 8) {
                        Label("拉闸撤离剩余", systemImage: "airplane.departure")
                        Spacer(minLength: 12)
                        timerPill(to: context.state.extractEndDate)
                    }
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .activityBackgroundTint(Color.accentColor.opacity(0.15))
            .activitySystemActionForegroundColor(Color.accentColor)

        } dynamicIsland: { context in
            DynamicIsland {
                // 移除 .leading 与 .trailing 区域，仅保留中心与底部
                DynamicIslandExpandedRegion(.center) {
                    VStack(spacing: 1) {
                        Text("本局剩余")
                            .font(.body)
                            .foregroundStyle(.secondary)
                        Text(timerInterval: Date.now...context.state.mainEndDate, countsDown: true)
                            .font(.system(size: 32, weight: .bold, design: .monospaced))
                    }
                }
                DynamicIslandExpandedRegion(.bottom) {
                    HStack(spacing: 10) {
                        HStack(spacing: 6) {
                            Image(systemName: "arrow.up")
                            Text(timerInterval: Date.now...context.state.ascendEndDate, countsDown: true)
                                .font(.system(.caption, design: .monospaced))
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(Capsule().fill(Color.secondary.opacity(0.12)))

                        HStack(spacing: 6) {
                            Image(systemName: "airplane.departure")
                            Text(timerInterval: Date.now...context.state.extractEndDate, countsDown: true)
                                .font(.system(.caption, design: .monospaced))
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(Capsule().fill(Color.secondary.opacity(0.12)))

                        Spacer(minLength: 0)
                    }
                    .frame(maxWidth: .infinity, alignment: .center)
                    .foregroundStyle(.primary)
                }
            } compactLeading: {
                // 极简式（相连）左侧显示应用图标（来自扩展的 Assets.xcassets）
                Image("LiveActivityIcon")
                    .renderingMode(.original)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 32, height: 32)
            } compactTrailing: {
                // 极简式（相连）右侧显示主倒计时
                Text(timerInterval: Date.now...context.state.mainEndDate, countsDown: true)
                    .font(.system(.caption2, design: .monospaced))
            } minimal: {
                // 极简式（分离）显示应用图标（来自扩展的 Assets.xcassets）
                Image("LiveActivityIcon")
                    .renderingMode(.original)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 32, height: 32)
            }
            .keylineTint(Color.accentColor)
        }
    }
}

private func phaseLabel(_ phase: GameTimerAttributes.ContentState.Phase) -> String {
    switch phase {
    case .idle: return "等待"
    case .running: return "进行中"
    case .ended: return "已结束"
    }
}

private func timerPill(to end: Date) -> some View {
    Text(timerInterval: Date.now...end, countsDown: true)
        .font(.system(.body, design: .monospaced))
        .lineLimit(1)
        .frame(width: 76, alignment: .trailing) // 统一等宽
        .padding(.horizontal, 10)
        .padding(.vertical, 4)
        .background(Capsule().fill(Color.secondary.opacity(0.12)))
}

// MARK: - Previews
extension GameTimerAttributes {
    fileprivate static var preview: GameTimerAttributes {
        GameTimerAttributes(title: "倒计时")
    }
}

extension GameTimerAttributes.ContentState {
    fileprivate static var sample: GameTimerAttributes.ContentState {
        let start = Date()
        return GameTimerAttributes.ContentState(
            phase: .running,
            mainEndDate: start.addingTimeInterval(25*60),
            ascendEndDate: start.addingTimeInterval(13*60),
            extractEndDate: start.addingTimeInterval(6*60),
            remindAscend: true,
            remindExtract: true
        )
    }
}

#Preview("Live Activity", as: .content, using: GameTimerAttributes.preview) {
    BBALiveActivity()
} contentStates: {
    GameTimerAttributes.ContentState.sample
}
