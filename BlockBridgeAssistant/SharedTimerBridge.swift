import Foundation

/// App 与 Widget 通过 App Group 共享的计时数据写入端
enum SharedTimerBridge {
    static let suiteId = "group.blockbridgeassistant"
    static let key = "timer_state_v1"

    struct Payload: Codable {
        var phase: String // idle / running / ended
        var mainEnd: Date?
        var ascendEnd: Date?
        var extractEnd: Date?
    }

    private static var defaults: UserDefaults? { UserDefaults(suiteName: suiteId) }

    static func save(phase: String, mainEnd: Date?, ascendEnd: Date?, extractEnd: Date?) {
        guard let defaults else { return }
        let payload = Payload(phase: phase, mainEnd: mainEnd, ascendEnd: ascendEnd, extractEnd: extractEnd)
        if let data = try? JSONEncoder().encode(payload) {
            defaults.set(data, forKey: key)
        }
    }

    static func clear() {
        defaults?.removeObject(forKey: key)
    }
}
