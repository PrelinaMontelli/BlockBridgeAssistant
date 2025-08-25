//
//  ContentView.swift
//  BlockBridgeAssistant
//
//  Created by Prelina  on 2025/8/20.
//

import SwiftUI
import SwiftData

struct ContentView: View {
    @StateObject private var timerManager = GameTimerManager()
    private let pois = POIDataProvider.all()    
    @StateObject private var spawnManager = SpawnManager()
    @State private var selectedTab: AppTab = .timer

    enum AppTab { case timer, map }

    var body: some View {
        TabView(selection: $selectedTab) {
            timerTab
                .tabItem { Label("计时", systemImage: "timer") }
                .tag(AppTab.timer)
            MapContainerView(spawnManager: spawnManager, pois: pois)
                .tabItem { Label("地图", systemImage: selectedTab == .map ? "map.fill" : "map") }
                .tag(AppTab.map)
        }
        .onOpenURL { url in
            guard url.scheme == "blockbridge" else { return }
            if url.host == "action", url.path == "/start" {
                selectedTab = .timer
                timerManager.start()
            } else if url.host == "open", url.path == "/timer" {
                selectedTab = .timer
            }
        }
    }

    private var timerTab: some View {
        NavigationStack {
            ZStack {
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) { timerSection }
                        .padding()
                }
                if let msg = timerManager.flashMessage { fullScreenFlash(message: msg) }
            }
            .animation(.easeInOut(duration: 0.45), value: timerManager.flashMessage)
            .navigationTitle("倒计时")
        }
    }

    private func fullScreenFlash(message: String) -> some View {
        ZStack {
            Color.black.opacity(0.55).ignoresSafeArea()
            VStack(spacing: 28) {
                Image(systemName: flashIcon(for: message))
                    .resizable()
                    .scaledToFit()
                    .frame(width: 120, height: 120)
                    .foregroundStyle(LinearGradient(colors: [.orange, .red], startPoint: .top, endPoint: .bottom))
                Text(message)
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                    .multilineTextAlignment(.center)
                    .foregroundColor(.white)
                    .padding(.horizontal, 32)
                Text("点击关闭")
                    .font(.caption)
                    .foregroundColor(.white.opacity(0.7))
            }
            .padding(.bottom, 40)
        }
        .transition(.opacity)
        .onTapGesture { timerManager.flashMessage = nil }
        .accessibilityAddTraits(.isModal)
    }

    private func flashIcon(for message: String) -> String {
        if message.contains("飞升") || message.lowercased().contains("rocket") { return "arrow.up.circle.fill" }
        if message.contains("撤离") { return "flag.checkered.circle.fill" }
        return "exclamationmark.triangle.fill"
    }

    private var timerSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("本局剩余倒计时").font(.headline)
            HStack(alignment: .firstTextBaseline, spacing: 12) {
                Text(timerManager.mainRemaining.asClockString())
                    .font(.system(size: 42, weight: .bold, design: .monospaced))
                    .contentTransition(.numericText())
                VStack(alignment: .leading, spacing: 4) {
                    if timerManager.state == .idle { Text("等待落地开始") }
                    if timerManager.state == .ended { Text("已结束") }
                }
                Spacer()
                VStack(spacing: 8) {
                    if timerManager.state == .idle {
                        Button("落地开始") { timerManager.start() }.buttonStyle(.borderedProminent)
                    } else if timerManager.state == .running {
                        Button("重置") { timerManager.reset() }.buttonStyle(.bordered)
                    } else if timerManager.state == .ended {
                        Button("重新开始") { timerManager.reset(); timerManager.start() }.buttonStyle(.borderedProminent)
                    }
                }
            }
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Label("飞升 剩余", systemImage: "arrow.up")
                    Spacer()
                    Text(timerManager.ascendRemaining.asClockString())
                        .font(.system(.title2, design: .monospaced))
                        .contentTransition(.numericText())
                    Toggle("提醒", isOn: $timerManager.remindAscend).toggleStyle(.switch).frame(maxWidth: 90)
                }
                HStack {
                    Label("拉闸撤离剩余", systemImage: "airplane.departure")
                    Spacer()
                    Text(timerManager.extractRemaining.asClockString())
                        .font(.system(.title2, design: .monospaced))
                        .contentTransition(.numericText())
                    Toggle("提醒", isOn: $timerManager.remindExtract).toggleStyle(.switch).frame(maxWidth: 90)
                }
            }
            .font(.subheadline)
#if DEBUG
            Divider()
            debugPanel
#endif
        }
    }

#if DEBUG
    private var debugPanel: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("DEBUG 工具").font(.caption).foregroundColor(.secondary)
            HStack { Button("触发 飞升 1 分钟") { timerManager.debugTriggerAscendOneMinute() }; Button("触发撤离 1 分钟") { timerManager.debugTriggerExtractOneMinute() } }
                .buttonStyle(.bordered)
            HStack { Button("触发 1:50 提醒") { timerManager.debugTriggerRunToAscend() }; Button("快设剩余 120s") { timerManager.debugSetMainRemaining(seconds: 120) } }
                .buttonStyle(.bordered)
            HStack { Button("设剩余 70s") { timerManager.debugSetMainRemaining(seconds: 70) }; Button("设剩余 50s") { timerManager.debugSetMainRemaining(seconds: 50) } }
                .buttonStyle(.bordered)
        }
        .font(.footnote)
    }
#endif
}

#Preview { ContentView() }
