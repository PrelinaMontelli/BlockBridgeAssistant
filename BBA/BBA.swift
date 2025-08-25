//
//  BBA.swift
//  BBA
//
//  Created by Prelina  on 2025/8/25.
//

import WidgetKit
import SwiftUI
#if canImport(ActivityKit)
import ActivityKit
#endif

struct Provider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> SimpleEntry {
        SimpleEntry(date: Date(), phase: .idle, mainEnd: nil, ascendEnd: nil, extractEnd: nil)
    }

    func snapshot(for configuration: ConfigurationAppIntent, in context: Context) async -> SimpleEntry {
        await fetchCurrentEntry()
    }
    
    func timeline(for configuration: ConfigurationAppIntent, in context: Context) async -> Timeline<SimpleEntry> {
        let entry = await fetchCurrentEntry()
        // 让系统自行用 .timer 样式刷新；我们保守每 15 分钟刷新一次时间线
        let next = Calendar.current.date(byAdding: .minute, value: 15, to: Date()) ?? Date().addingTimeInterval(900)
        return Timeline(entries: [entry], policy: .after(next))
    }

    private func fetchCurrentEntry() async -> SimpleEntry {
        #if canImport(ActivityKit)
        if let activity = Activity<GameTimerAttributes>.activities.first {
            let state = activity.content.state
            return SimpleEntry(date: Date(), phase: state.phase, mainEnd: state.mainEndDate, ascendEnd: state.ascendEndDate, extractEnd: state.extractEndDate)
        }
        #endif
        // 兜底：从 App Group 读取
        if let defaults = UserDefaults(suiteName: "group.blockbridgeassistant"),
           let data = defaults.data(forKey: "timer_state_v1"),
           let payload = try? JSONDecoder().decode(SharedPayload.self, from: data) {
            let phase: GameTimerAttributes.ContentState.Phase = {
                switch payload.phase { case "running": return .running; case "ended": return .ended; default: return .idle }
            }()
            return SimpleEntry(date: Date(), phase: phase, mainEnd: payload.mainEnd, ascendEnd: payload.ascendEnd, extractEnd: payload.extractEnd)
        }
        return SimpleEntry(date: Date(), phase: .idle, mainEnd: nil, ascendEnd: nil, extractEnd: nil)
    }
}

// 与 SharedTimerBridge.Payload 对齐（复制一份到 Widget 侧使用）
fileprivate struct SharedPayload: Codable {
    var phase: String
    var mainEnd: Date?
    var ascendEnd: Date?
    var extractEnd: Date?
}

struct SimpleEntry: TimelineEntry {
    let date: Date
    let phase: GameTimerAttributes.ContentState.Phase
    let mainEnd: Date?
    let ascendEnd: Date?
    let extractEnd: Date?
}

struct BBAEntryView : View {
    @Environment(\.widgetFamily) private var family
    var entry: Provider.Entry

    var body: some View {
        if entry.mainEnd == nil { // 未开始
            idleView
        } else {
            switch family {
            case .systemSmall:
                small
            case .systemMedium:
                medium
            default:
                medium
            }
        }
    }

    // MARK: - Idle
    private var idleView: some View {
        ZStack {
            GeometryReader { proxy in
                Image("LiveActivityIcon")
                    .renderingMode(.original)
                    .resizable()
                    .scaledToFill()
                    .frame(width: proxy.size.width, height: proxy.size.height)
                    .clipped()
            }
            // 轻微暗化，保证按钮对比度可读
            LinearGradient(colors: [Color.black.opacity(0.25), Color.black.opacity(0.15)], startPoint: .top, endPoint: .bottom)

            // 中偏下位置的胶囊按钮（无图标）
            VStack {
                Spacer()
                Link(destination: URL(string: "blockbridge://action/start")!) {
                    Text("堵桥来")
                        .font(.headline)
                        .foregroundColor(.white)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                        .background(Capsule().fill(Color.accentColor.opacity(0.9)))
                }
                Spacer().frame(height: 24)
            }
        }
        .padding()
    }

    // MARK: - Running (small)
    private var small: some View {
        VStack(alignment: .leading, spacing: 8) {
            labelRow
            mainTimer
            subTimers(compact: true)
        }
        .padding()
        .widgetURL(URL(string: "blockbridge://open/timer"))
    }

    private func subTimers(compact: Bool) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            miniPill(title: "飞升", systemImage: "arrow.up", end: entry.ascendEnd)
            miniPill(title: "撤离", systemImage: "airplane.departure", end: entry.extractEnd)
        }
    }

    private func miniPill(title: String, systemImage: String, end: Date?) -> some View {
        HStack(spacing: 6) {
            // 小号仅显示图标，避免文字占位导致省略号
            Image(systemName: systemImage)
                .font(.caption)
            Spacer(minLength: 4)
            valuePill(end: end, width: 70)
        }
    }

    // MARK: - Running (medium)
    private var medium: some View {
        VStack(alignment: .leading, spacing: 8) {
            labelRow
            HStack(alignment: .top, spacing: 12) {
                // 三列布局：本局 / 飞升 / 撤离
                vColumn(title: "本局", end: entry.mainEnd)
                vColumn(title: "飞升", end: entry.ascendEnd)
                vColumn(title: "撤离", end: entry.extractEnd)
            }
        }
        .padding()
        .widgetURL(URL(string: "blockbridge://open/timer"))
    }

    // 竖向一列（标题 + 值胶囊）
    private func vColumn(title: String, end: Date?) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.caption).foregroundStyle(.secondary)
            if title == "本局" { // 主计时给更大字号
                if let end { Text(timerInterval: Date.now...end, countsDown: true).font(.system(size: 26, weight: .bold, design: .monospaced)) }
                else { Text("--:--").font(.system(size: 26, weight: .bold, design: .monospaced)).foregroundStyle(.secondary) }
            } else {
                valuePill(end: end, width: 78)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // 通用等宽胶囊
    private func valuePill(end: Date?, width: CGFloat) -> some View {
        Group {
            if let end {
                Text(timerInterval: Date.now...end, countsDown: true)
                    .font(.system(.caption, design: .monospaced))
                    .lineLimit(1)
                    .frame(width: width, alignment: .trailing)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(Color.secondary.opacity(0.12)))
            } else {
                Text("--:--")
                    .font(.system(.caption, design: .monospaced))
                    .foregroundStyle(.secondary)
                    .frame(width: width, alignment: .trailing)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(Color.secondary.opacity(0.08)))
            }
        }
    }

    // Header label row
    private var labelRow: some View {
        HStack(spacing: 6) {
            Image("LiveActivityIcon").renderingMode(.original).resizable().scaledToFit().frame(width: 16, height: 16)
            Text("本局剩余").font(.caption).foregroundStyle(.secondary)
            Spacer()
        }
    }

    private var mainTimer: some View {
        if let end = entry.mainEnd {
            return AnyView(Text(timerInterval: Date.now...end, countsDown: true)
                .font(.system(size: family == .systemSmall ? 26 : 32, weight: .bold, design: .monospaced)))
        } else {
            return AnyView(Text("--:--").font(.headline).foregroundStyle(.secondary))
        }
    }
}

struct BBA: Widget {
    let kind: String = "BBA"

    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: kind, intent: ConfigurationAppIntent.self, provider: Provider()) { entry in
            BBAEntryView(entry: entry)
                .containerBackground(.fill.tertiary, for: .widget)
        }
        .configurationDisplayName("本局倒计时")
        .description("显示当前局主倒计时与飞升/撤离剩余。")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

#Preview(as: .systemSmall) {
    BBA()
} timeline: {
    SimpleEntry(date: .now, phase: .idle, mainEnd: nil, ascendEnd: nil, extractEnd: nil)
    SimpleEntry(date: .now, phase: .running, mainEnd: Date().addingTimeInterval(25*60), ascendEnd: Date().addingTimeInterval(13*60), extractEnd: Date().addingTimeInterval(6*60))
}
