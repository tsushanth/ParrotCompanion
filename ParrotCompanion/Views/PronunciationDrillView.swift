import SwiftUI

struct PronunciationDrillView: View {
    @EnvironmentObject private var store: PhraseStore
    @StateObject private var scorer = PronunciationScorer()
    @State private var phrase: Phrase? = nil
    @State private var permissionGranted = false

    var body: some View {
        VStack(spacing: 24) {
            if let p = phrase {
                VStack(spacing: 6) {
                    Text(p.spanish)
                        .font(.system(size: 34, weight: .bold, design: .rounded))
                    Text(p.english)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .padding(.top, 32)
            }

            Spacer()

            transcriptCard

            Spacer()

            controlButton

            if scorer.state == .scored {
                Button("Next phrase") { nextPhrase() }
                    .buttonStyle(.bordered)
            }
        }
        .padding()
        .onAppear {
            phrase = store.nextDue
            Task { permissionGranted = await scorer.requestPermissions() }
        }
    }

    private var transcriptCard: some View {
        VStack(spacing: 14) {
            switch scorer.state {
            case .idle:
                Text("Tap the mic and read the phrase aloud.")
                    .foregroundStyle(.secondary)
            case .listening:
                ListeningPulse()
                Text(scorer.transcript.isEmpty ? "Listening…" : scorer.transcript)
                    .font(.title3)
                    .multilineTextAlignment(.center)
            case .scored:
                ScoreRing(score: scorer.score)
                Text("Heard: \(scorer.transcript)")
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            case .denied:
                Text("Mic + Speech permission required.\nSettings → Parrot Companion.")
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.secondary)
            case .error:
                Text("Couldn't start the recognizer.")
                    .foregroundStyle(.red)
            }
        }
        .frame(maxWidth: .infinity, minHeight: 180)
        .padding()
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16))
    }

    private var controlButton: some View {
        Button {
            guard let p = phrase else { return }
            switch scorer.state {
            case .listening: scorer.stop()
            default: scorer.start(targetPhrase: p.spanish)
            }
        } label: {
            Image(systemName: scorer.state == .listening ? "stop.fill" : "mic.fill")
                .font(.system(size: 36))
                .frame(width: 92, height: 92)
                .foregroundStyle(.white)
                .background(Circle().fill(scorer.state == .listening ? Color.red : Color.orange))
        }
        .disabled(!permissionGranted)
    }

    private func nextPhrase() {
        if let p = phrase {
            store.record(p, recalled: scorer.score >= 70)
        }
        phrase = store.nextDue
        scorer.score = 0
        scorer.transcript = ""
        scorer.state = .idle
    }
}

private struct ScoreRing: View {
    let score: Int

    var color: Color {
        score >= 85 ? .green : score >= 60 ? .orange : .red
    }

    var body: some View {
        ZStack {
            Circle()
                .stroke(color.opacity(0.18), lineWidth: 10)
            Circle()
                .trim(from: 0, to: CGFloat(score) / 100)
                .stroke(color, style: StrokeStyle(lineWidth: 10, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .animation(.easeOut(duration: 0.4), value: score)
            VStack {
                Text("\(score)")
                    .font(.system(size: 36, weight: .bold, design: .rounded))
                Text("score")
                    .font(.caption2.smallCaps())
                    .foregroundStyle(.secondary)
            }
        }
        .frame(width: 120, height: 120)
    }
}

private struct ListeningPulse: View {
    @State private var animating = false

    var body: some View {
        Circle()
            .fill(Color.orange.opacity(0.7))
            .frame(width: 28, height: 28)
            .scaleEffect(animating ? 1.25 : 0.9)
            .animation(.easeInOut(duration: 0.7).repeatForever(autoreverses: true), value: animating)
            .onAppear { animating = true }
    }
}
