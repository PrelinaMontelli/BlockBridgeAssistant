import Foundation
#if canImport(ActivityKit)
import ActivityKit

struct GameTimerAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable {
        enum Phase: String, Codable, Hashable { case idle, running, ended }
        var phase: Phase
        var mainEndDate: Date
        var ascendEndDate: Date
        var extractEndDate: Date
        var remindAscend: Bool
        var remindExtract: Bool
    }
    // Static, non-changing attributes during the activity lifecycle
    var title: String = "倒计时"
}
#endif
