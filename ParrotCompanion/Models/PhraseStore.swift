import Foundation
import Combine

/// App Group: enables Widget + Live Activity + main app to share the same SRS state.
/// Replace with your Parrot API client at the marked integration points.
final class PhraseStore: ObservableObject {
    static let shared = PhraseStore()

    static let appGroupID = "group.com.parrotapp.companion"
    private static let storageKey = "phrases.v1"
    private static let streakKey = "streak.v1"

    @Published private(set) var phrases: [Phrase] = []
    @Published private(set) var streakDays: Int = 0
    @Published private(set) var minutesUntilNextReview: Int = 0

    private let defaults: UserDefaults

    private init() {
        // Falls back to .standard when the App Group isn't configured (dev/preview).
        self.defaults = UserDefaults(suiteName: Self.appGroupID) ?? .standard
        load()
    }

    // MARK: Read

    var dueNow: [Phrase] {
        phrases.filter { $0.dueAt <= .now }.sorted { $0.dueAt < $1.dueAt }
    }

    var nextDue: Phrase? { dueNow.first ?? phrases.min(by: { $0.dueAt < $1.dueAt }) }

    // MARK: SRS

    /// Leitner-style boxes. Replace with Parrot's server-side SRS once wired up.
    /// Box intervals are deliberately tighter than classic Anki for short-form-video pacing.
    private static let boxIntervals: [TimeInterval] = [
        60 * 10,        // box 0: 10 min
        60 * 60 * 4,    // box 1: 4 hrs
        60 * 60 * 24,   // box 2: 1 day
        60 * 60 * 24 * 3,
        60 * 60 * 24 * 7,
        60 * 60 * 24 * 21
    ]

    func record(_ phrase: Phrase, recalled: Bool) {
        guard let idx = phrases.firstIndex(where: { $0.id == phrase.id }) else { return }
        var p = phrases[idx]
        p.lastSeen = .now
        if recalled {
            p.box = min(p.box + 1, Self.boxIntervals.count - 1)
        } else {
            p.box = max(p.box - 1, 0)
        }
        p.dueAt = Date().addingTimeInterval(Self.boxIntervals[p.box])
        phrases[idx] = p
        persist()
    }

    func seedIfEmpty() {
        guard phrases.isEmpty else { return }
        phrases = Phrase.demo
        persist()
    }

    // MARK: Streak

    func markPracticedToday() {
        let cal = Calendar.current
        let last = defaults.object(forKey: "streak.lastDay") as? Date
        if let last, cal.isDateInToday(last) { return }
        if let last, cal.isDate(last, inSameDayAs: cal.date(byAdding: .day, value: -1, to: .now) ?? .now) {
            streakDays += 1
        } else {
            streakDays = 1
        }
        defaults.set(Date.now, forKey: "streak.lastDay")
        defaults.set(streakDays, forKey: Self.streakKey)
    }

    // MARK: Persistence

    private func persist() {
        if let data = try? JSONEncoder().encode(phrases) {
            defaults.set(data, forKey: Self.storageKey)
        }
        recomputeNextReviewETA()
    }

    private func load() {
        if let data = defaults.data(forKey: Self.storageKey),
           let decoded = try? JSONDecoder().decode([Phrase].self, from: data) {
            phrases = decoded
        }
        streakDays = defaults.integer(forKey: Self.streakKey)
        recomputeNextReviewETA()
    }

    private func recomputeNextReviewETA() {
        guard let next = nextDue else { minutesUntilNextReview = 0; return }
        minutesUntilNextReview = max(0, Int(next.dueAt.timeIntervalSinceNow / 60))
    }
}
