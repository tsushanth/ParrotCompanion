import SwiftUI
import ActivityKit

struct ContentView: View {
    @EnvironmentObject private var store: PhraseStore
    @State private var showingAudio = false
    @State private var showingDrill = false
    @State private var liveActivityAlert: LiveActivityAlert?
    @State private var activeActivityID: String?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    StreakCard(days: store.streakDays, minutesToNext: store.minutesUntilNextReview)

                    VStack(spacing: 12) {
                        ModeRow(
                            icon: "headphones",
                            title: "Hands-free review",
                            subtitle: "AirPods + Lock Screen. Walk, drive, dishes.",
                            cta: "Start"
                        ) { showingAudio = true }

                        ModeRow(
                            icon: "mic.fill",
                            title: "Pronunciation drill",
                            subtitle: "On-device speech recognition. Tap to score.",
                            cta: "Open"
                        ) { showingDrill = true }

                        ModeRow(
                            icon: "rectangle.on.rectangle.angled",
                            title: "Home Screen widget",
                            subtitle: "Today's phrase + streak. Long-press home → add widget.",
                            cta: nil
                        ) { }

                        ModeRow(
                            icon: "lock.iphone",
                            title: "Lock Screen Live Activity",
                            subtitle: activeActivityID == nil
                                ? "Shows next review countdown."
                                : "Running — lock screen to see it.",
                            cta: activeActivityID == nil ? "Start" : "Stop"
                        ) {
                            activeActivityID == nil ? startLiveActivity() : stopLiveActivity()
                        }
                    }
                    .padding(.horizontal)

                    DueListSection(phrases: Array(store.dueNow.prefix(5)))
                }
                .padding(.vertical)
            }
            .navigationTitle("Parrot Companion")
            .sheet(isPresented: $showingAudio) { ReviewSessionView() }
            .sheet(isPresented: $showingDrill) { PronunciationDrillView() }
            .alert(item: $liveActivityAlert) { alert in
                Alert(
                    title: Text(alert.title),
                    message: Text(alert.message),
                    dismissButton: .default(Text("OK"))
                )
            }
            .onAppear {
                activeActivityID = Activity<StreakAttributes>.activities.first?.id
            }
        }
    }

    private func startLiveActivity() {
        let info = ActivityAuthorizationInfo()
        guard info.areActivitiesEnabled else {
            liveActivityAlert = .init(
                title: "Live Activities are off",
                message: "Settings → Parrot Companion → Live Activities → on. Then try again."
            )
            return
        }

        let attrs = StreakAttributes(startedAt: .now)
        let state = StreakAttributes.ContentState(
            streakDays: max(store.streakDays, 1),
            nextPhrase: store.nextDue?.spanish ?? "¿Qué tal?",
            minutesUntilNext: store.minutesUntilNextReview
        )

        do {
            let activity = try Activity<StreakAttributes>.request(
                attributes: attrs,
                content: .init(state: state, staleDate: .now.addingTimeInterval(60 * 60 * 2)),
                pushType: nil
            )
            activeActivityID = activity.id
            liveActivityAlert = .init(
                title: "Live Activity started",
                message: "Lock your phone (⌘+L in simulator) to see it on the lock screen."
            )
        } catch {
            liveActivityAlert = .init(
                title: "Couldn't start Live Activity",
                message: error.localizedDescription
            )
        }
    }

    private func stopLiveActivity() {
        Task {
            for activity in Activity<StreakAttributes>.activities {
                await activity.end(nil, dismissalPolicy: .immediate)
            }
            await MainActor.run { activeActivityID = nil }
        }
    }
}

private struct LiveActivityAlert: Identifiable {
    let id = UUID()
    let title: String
    let message: String
}

private struct StreakCard: View {
    let days: Int
    let minutesToNext: Int

    var body: some View {
        VStack(spacing: 6) {
            Text("\(days) day streak")
                .font(.system(size: 34, weight: .bold, design: .rounded))
            Text(minutesToNext == 0 ? "Reviews ready now" : "Next review in \(minutesToNext) min")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 28)
        .background(
            LinearGradient(colors: [.orange.opacity(0.15), .yellow.opacity(0.08)],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
        )
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .padding(.horizontal)
    }
}

private struct ModeRow: View {
    let icon: String
    let title: String
    let subtitle: String
    let cta: String?
    let action: () -> Void

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: icon)
                .font(.title2)
                .frame(width: 40, height: 40)
                .foregroundStyle(.orange)
                .background(.orange.opacity(0.12), in: RoundedRectangle(cornerRadius: 10))

            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.headline)
                Text(subtitle).font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            if let cta {
                Button(cta, action: action)
                    .buttonStyle(.borderedProminent)
                    .controlSize(.small)
            }
        }
        .padding()
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 14))
    }
}

private struct DueListSection: View {
    let phrases: [Phrase]

    var body: some View {
        if !phrases.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                Text("Due now")
                    .font(.headline)
                    .padding(.horizontal)
                ForEach(phrases) { p in
                    HStack {
                        VStack(alignment: .leading) {
                            Text(p.spanish).font(.body.weight(.medium))
                            Text(p.english).font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Text("Box \(p.box)").font(.caption2).foregroundStyle(.tertiary)
                    }
                    .padding(.horizontal)
                    .padding(.vertical, 8)
                    .background(Color(.secondarySystemGroupedBackground))
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                    .padding(.horizontal)
                }
            }
        }
    }
}
