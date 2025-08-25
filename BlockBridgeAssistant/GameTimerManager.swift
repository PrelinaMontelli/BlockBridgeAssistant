import Foundation
import Combine
import UserNotifications
import UIKit
#if canImport(ActivityKit)
import ActivityKit
#endif
#if canImport(WidgetKit)
import WidgetKit
#endif

class GameTimerManager: ObservableObject {
    enum State { case idle, running, ended }

    // Total game duration 30 minutes
    static let totalDuration: TimeInterval = 30 * 60
    static let ascendThreshold: TimeInterval = 12 * 60   // When main remaining reaches 12:00 ascend phase ends
    static let extractThreshold: TimeInterval = 5 * 60   // When main remaining reaches 5:00 extract phase ends
    private let runToAscendReminderMark: Int = 110 // 1分50秒

    @Published private(set) var state: State = .idle
    @Published private(set) var startDate: Date? = nil
    @Published private(set) var now: Date = Date()
    // 移除 UI 弹层使用，保留占位避免其他引用崩溃
    @Published var flashMessage: String? = nil // 不再用于显示，仅保留兼容

    // Reminder toggles
    @Published var remindAscend: Bool = false { didSet { syncLiveActivity() } }
    @Published var remindExtract: Bool = false { didSet { syncLiveActivity() } }

    // Reminder trigger flags
    private var ascendOneMinuteWarned = false
    private var extractOneMinuteWarned = false
    private var runToAscendWarned = false

    private var tickTimer: DispatchSourceTimer?

    #if canImport(ActivityKit)
    private var activity: Activity<GameTimerAttributes>? = nil
    #endif

    // MARK: - Public API
    func start() {
        guard state == .idle else { return }
        requestNotificationAuthIfNeeded()
        startDate = Date()
        state = .running
        ascendOneMinuteWarned = false
        extractOneMinuteWarned = false
        runToAscendWarned = false
        startTicking()
        startLiveActivityIfPossible()
    }

    func reset() {
        stopTicking()
        state = .idle
        startDate = nil
        now = Date()
        ascendOneMinuteWarned = false
        extractOneMinuteWarned = false
        runToAscendWarned = false
        endLiveActivity()
    }

    // MARK: - Computed
    var mainRemaining: TimeInterval { // Remaining time until game end
        guard state != .idle, let start = startDate else { return GameTimerManager.totalDuration }
        let elapsed = now.timeIntervalSince(start)
        let remaining = Self.totalDuration - elapsed
        return max(0, remaining)
    }

    var ascendRemaining: TimeInterval { // Time left until ascend phase ends (12:00 remaining in main)
        max(0, mainRemaining - Self.ascendThreshold)
    }

    var extractRemaining: TimeInterval { // Time left until extract phase ends (5:00 remaining in main)
        max(0, mainRemaining - Self.extractThreshold)
    }

    // MARK: - Internal ticking
    private func startTicking() {
        let timer = DispatchSource.makeTimerSource(queue: DispatchQueue.global(qos: .userInteractive))
        // 100 ms precision
        timer.schedule(deadline: .now(), repeating: 0.1)
        timer.setEventHandler { [weak self] in
            guard let self else { return }
            let current = Date()
            DispatchQueue.main.async {
                self.now = current
                self.evaluateReminders()
                self.syncLiveActivity()
                if self.mainRemaining <= 0, self.state == .running {
                    self.state = .ended
                    self.stopTicking()
                    self.endLiveActivity()
                }
            }
        }
        tickTimer = timer
        timer.resume()
    }

    private func stopTicking() {
        tickTimer?.cancel()
        tickTimer = nil
    }

    private func evaluateReminders() {
        if remindAscend && !ascendOneMinuteWarned && Int(ascendRemaining) == 60 {
            ascendOneMinuteWarned = true
            notify("飞升 1 分钟即将结束")
        }
        if remindExtract && !extractOneMinuteWarned && Int(extractRemaining) == 60 {
            extractOneMinuteWarned = true
            notify("撤离阶段 1 分钟即将结束")
        }
        if !runToAscendWarned && Int(mainRemaining) == runToAscendReminderMark {
            runToAscendWarned = true
            notify("快跑到飞升去！！")
        }
    }

    private func notify(_ message: String) {
        flashMessage = message // 恢复局内提示
        scheduleLocalNotification(text: message)
        playHaptic()
        print("[Reminder] \(message)")
        // 5 秒后自动清除 flashMessage
        DispatchQueue.main.asyncAfter(deadline: .now() + 5) { [weak self] in
            if self?.flashMessage == message { self?.flashMessage = nil }
        }
    }

    private func playHaptic() {
        DispatchQueue.main.async {
            let generator = UINotificationFeedbackGenerator()
            generator.prepare()
            generator.notificationOccurred(.warning)
        }
    }

    private func requestNotificationAuthIfNeeded() {
        UNUserNotificationCenter.current().getNotificationSettings { settings in
            if settings.authorizationStatus == .notDetermined {
                UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { _, _ in }
            }
        }
    }

    private func scheduleLocalNotification(text: String) {
        let content = UNMutableNotificationContent()
        content.title = "提示"
        content.body = text
        content.sound = .default
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 0.1, repeats: false)
        let req = UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: trigger)
        UNUserNotificationCenter.current().add(req)
    }

    // MARK: - Live Activity
    private func startLiveActivityIfPossible() {
        #if canImport(ActivityKit)
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }
        guard let start = startDate else { return }
        let mainEnd = start.addingTimeInterval(Self.totalDuration)
        let ascendEnd = start.addingTimeInterval(Self.totalDuration - Self.ascendThreshold)
        let extractEnd = start.addingTimeInterval(Self.totalDuration - Self.extractThreshold)
        let attributes = GameTimerAttributes(title: "倒计时")
        let content = GameTimerAttributes.ContentState(
            phase: .running,
            mainEndDate: mainEnd,
            ascendEndDate: ascendEnd,
            extractEndDate: extractEnd,
            remindAscend: remindAscend,
            remindExtract: remindExtract
        )
        do {
            activity = try Activity.request(attributes: attributes, content: .init(state: content, staleDate: nil))
        } catch {
            print("[LiveActivity] request failed: \(error)")
        }
        #endif
        // 写入 App Group 供 Widget 兜底读取
        SharedTimerBridge.save(
            phase: "running",
            mainEnd: startDate?.addingTimeInterval(Self.totalDuration),
            ascendEnd: startDate?.addingTimeInterval(Self.totalDuration - Self.ascendThreshold),
            extractEnd: startDate?.addingTimeInterval(Self.totalDuration - Self.extractThreshold)
        )
        #if canImport(WidgetKit)
        WidgetCenter.shared.reloadTimelines(ofKind: "BBA")
        #endif
    }

    private func syncLiveActivity() {
        let baseStart = startDate ?? Date()
        #if canImport(ActivityKit)
        if let activity {
            let phase: GameTimerAttributes.ContentState.Phase = {
                switch state { case .idle: return .idle; case .running: return .running; case .ended: return .ended }
            }()
            let content = GameTimerAttributes.ContentState(
                phase: phase,
                mainEndDate: baseStart.addingTimeInterval(Self.totalDuration),
                ascendEndDate: baseStart.addingTimeInterval(Self.totalDuration - Self.ascendThreshold),
                extractEndDate: baseStart.addingTimeInterval(Self.totalDuration - Self.extractThreshold),
                remindAscend: remindAscend,
                remindExtract: remindExtract
            )
            Task { await activity.update(using: content) }
        }
        #endif
        // 同步 App Group（无论是否存在 Live Activity 都写入，便于 Widget 兜底读取）
        let phaseStr: String = {
            switch state { case .idle: return "idle"; case .running: return "running"; case .ended: return "ended" }
        }()
        SharedTimerBridge.save(
            phase: phaseStr,
            mainEnd: baseStart.addingTimeInterval(Self.totalDuration),
            ascendEnd: baseStart.addingTimeInterval(Self.totalDuration - Self.ascendThreshold),
            extractEnd: baseStart.addingTimeInterval(Self.totalDuration - Self.extractThreshold)
        )
    }

    private func endLiveActivity() {
        #if canImport(ActivityKit)
        guard let activity else { return }
        let content = GameTimerAttributes.ContentState(
            phase: .ended,
            mainEndDate: Date(),
            ascendEndDate: Date(),
            extractEndDate: Date(),
            remindAscend: remindAscend,
            remindExtract: remindExtract
        )
        Task { await activity.end(using: content, dismissalPolicy: .immediate) }
        self.activity = nil
        #endif
        SharedTimerBridge.clear()
        #if canImport(WidgetKit)
        WidgetCenter.shared.reloadTimelines(ofKind: "BBA")
        #endif
    }

#if DEBUG
    // MARK: - Debug Helpers
    /// 手动触发“飞升 1 分钟即将结束”提醒
    func debugTriggerAscendOneMinute() { notify("飞升 1 分钟即将结束 (DEBUG)") }
    /// 手动触发“撤离阶段 1 分钟即将结束”提醒
    func debugTriggerExtractOneMinute() { notify("撤离阶段 1 分钟即将结束 (DEBUG)") }
    /// 手动触发“快跑到飞升去！！”提醒
    func debugTriggerRunToAscend() { notify("快跑到飞升去！！ (DEBUG)") }
    /// 快速设置主倒计时剩余秒数（若未开始则自动开始）。
    func debugSetMainRemaining(seconds: TimeInterval) {
        let clamped = max(0, min(seconds, Self.totalDuration))
        if state == .idle { startDate = Date(); state = .running; startTicking(); startLiveActivityIfPossible() }
        // 重新设置 startDate 让 mainRemaining = clamped
        startDate = Date().addingTimeInterval(-(Self.totalDuration - clamped))
        now = Date()
        syncLiveActivity()
    }
#endif
}

// Helper formatting
extension TimeInterval {
    func asClockString(showMillis: Bool = false) -> String {
        let total = Int(self)
        let minutes = total / 60
        let seconds = total % 60
        if showMillis {
            let fractional = Int((self - floor(self)) * 100) // centiseconds
            return String(format: "%02d:%02d.%02d", minutes, seconds, fractional)
        } else {
            return String(format: "%02d:%02d", minutes, seconds)
        }
    }
}
