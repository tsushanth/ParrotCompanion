import Foundation
import ActivityKit

// Shared between main app target and the Live Activity widget extension.
struct StreakAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable {
        var streakDays: Int
        var nextPhrase: String
        var minutesUntilNext: Int
    }
    var startedAt: Date
}
