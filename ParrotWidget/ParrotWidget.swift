import WidgetKit
import SwiftUI
import ActivityKit

// MARK: - Home Screen Widget

struct ParrotEntry: TimelineEntry {
    let date: Date
    let phrase: Phrase
    let streakDays: Int
    let minutesUntilNext: Int
}

struct ParrotProvider: TimelineProvider {
    func placeholder(in context: Context) -> ParrotEntry {
        .init(date: .now, phrase: Phrase.demo[0], streakDays: 7, minutesUntilNext: 22)
    }

    func getSnapshot(in context: Context, completion: @escaping (ParrotEntry) -> Void) {
        completion(makeEntry())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<ParrotEntry>) -> Void) {
        // Refresh every 30 min — cheap and respects WidgetKit budget.
        let now = Date.now
        let entries = (0..<6).map { i in
            let d = now.addingTimeInterval(TimeInterval(i) * 60 * 30)
            return makeEntry(at: d)
        }
        completion(.init(entries: entries, policy: .after(now.addingTimeInterval(60 * 30))))
    }

    private func makeEntry(at date: Date = .now) -> ParrotEntry {
        let store = PhraseStore.shared
        let phrase = store.nextDue ?? Phrase.demo[Int.random(in: 0..<Phrase.demo.count)]
        return .init(
            date: date,
            phrase: phrase,
            streakDays: store.streakDays,
            minutesUntilNext: store.minutesUntilNextReview
        )
    }
}

struct ParrotWidgetView: View {
    @Environment(\.widgetFamily) var family
    var entry: ParrotEntry

    var body: some View {
        switch family {
        case .systemSmall: small
        case .systemMedium: medium
        case .systemLarge: large
        case .accessoryRectangular: lockRectangular
        case .accessoryInline: Text("🦜 \(entry.phrase.spanish)")
        default: small
        }
    }

    private var small: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("🦜").font(.title3)
                Spacer()
                Text("\(entry.streakDays)d").font(.caption2.bold()).foregroundStyle(.orange)
            }
            Spacer()
            Text(entry.phrase.spanish)
                .font(.system(size: 17, weight: .semibold, design: .rounded))
                .lineLimit(2)
                .minimumScaleFactor(0.7)
            Text(entry.phrase.english)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(2)
        }
        .padding(12)
        .containerBackground(for: .widget) {
            LinearGradient(colors: [.orange.opacity(0.18), .yellow.opacity(0.08)],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
        }
    }

    private var medium: some View {
        HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 6) {
                    Text("🦜")
                    Text("Today's phrase").font(.caption.smallCaps()).foregroundStyle(.secondary)
                }
                Text(entry.phrase.spanish)
                    .font(.system(size: 22, weight: .bold, design: .rounded))
                    .lineLimit(2)
                Text(entry.phrase.english)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Spacer()
                HStack {
                    Label("\(entry.streakDays) day streak", systemImage: "flame.fill")
                        .font(.caption.bold())
                        .foregroundStyle(.orange)
                    Spacer()
                    Text(entry.minutesUntilNext == 0 ? "Review ready" : "\(entry.minutesUntilNext)m")
                        .font(.caption.bold())
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(14)
        .containerBackground(for: .widget) {
            LinearGradient(colors: [.orange.opacity(0.15), .pink.opacity(0.06)],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
        }
    }

    private var large: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("🦜").font(.title)
                Text("Parrot Companion").font(.headline)
                Spacer()
                Label("\(entry.streakDays)", systemImage: "flame.fill")
                    .font(.headline).foregroundStyle(.orange)
            }

            Divider()

            Text(entry.phrase.spanish)
                .font(.system(size: 30, weight: .bold, design: .rounded))
            Text(entry.phrase.english)
                .font(.title3)
                .foregroundStyle(.secondary)

            Spacer()

            HStack {
                Image(systemName: entry.minutesUntilNext == 0 ? "play.circle.fill" : "clock")
                    .foregroundStyle(.orange)
                Text(entry.minutesUntilNext == 0 ? "Tap to start review" : "Next review in \(entry.minutesUntilNext) min")
                    .font(.subheadline.weight(.medium))
            }
        }
        .padding(16)
        .containerBackground(for: .widget) {
            LinearGradient(colors: [.orange.opacity(0.15), .yellow.opacity(0.05)],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
        }
    }

    private var lockRectangular: some View {
        VStack(alignment: .leading) {
            Text(entry.phrase.spanish).font(.headline).lineLimit(1)
            Text(entry.phrase.english).font(.caption).foregroundStyle(.secondary).lineLimit(1)
        }
    }
}

struct ParrotWidget: Widget {
    let kind: String = "ParrotWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: ParrotProvider()) { entry in
            ParrotWidgetView(entry: entry)
        }
        .configurationDisplayName("Daily Phrase")
        .description("Tap a phrase, build a streak, jump straight into review.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge, .accessoryRectangular, .accessoryInline])
    }
}

// MARK: - Live Activity (Lock Screen + Dynamic Island)

struct StreakLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: StreakAttributes.self) { context in
            HStack(spacing: 14) {
                ZStack {
                    Circle().fill(.orange.opacity(0.18))
                    Text("🦜").font(.title2)
                }
                .frame(width: 44, height: 44)

                VStack(alignment: .leading, spacing: 2) {
                    Text(context.state.nextPhrase)
                        .font(.headline)
                        .lineLimit(1)
                    Text(
                        context.state.minutesUntilNext == 0
                        ? "Reviews ready"
                        : "Next review in \(context.state.minutesUntilNext) min"
                    )
                    .font(.caption)
                    .foregroundStyle(.secondary)
                }

                Spacer()

                VStack {
                    Image(systemName: "flame.fill").foregroundStyle(.orange)
                    Text("\(context.state.streakDays)d").font(.caption.bold())
                }
            }
            .padding()
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Label("\(context.state.streakDays)", systemImage: "flame.fill")
                        .foregroundStyle(.orange)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Text("\(context.state.minutesUntilNext)m")
                        .font(.caption.bold())
                }
                DynamicIslandExpandedRegion(.center) {
                    Text(context.state.nextPhrase).font(.headline).lineLimit(1)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    Text("Parrot review").font(.caption).foregroundStyle(.secondary)
                }
            } compactLeading: {
                Text("🦜")
            } compactTrailing: {
                Text("\(context.state.streakDays)").font(.caption.bold())
            } minimal: {
                Text("🦜")
            }
        }
    }
}

@main
struct ParrotWidgetBundle: WidgetBundle {
    var body: some Widget {
        ParrotWidget()
        StreakLiveActivity()
    }
}
