import SwiftUI

struct ReviewSessionView: View {
    @StateObject private var engine = AudioReviewEngine()
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 0) {
            ZStack {
                LinearGradient(colors: [.orange.opacity(0.25), .pink.opacity(0.18), .clear],
                               startPoint: .top, endPoint: .bottom)
                    .ignoresSafeArea()

                VStack(spacing: 28) {
                    progressBar
                    Spacer()
                    phraseDisplay
                    Spacer()
                    controls
                    Text("Lock the screen — playback continues via AirPods / CarPlay.")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .padding(.bottom)
                }
                .padding()
            }
        }
        .onAppear { engine.start() }
        .onDisappear { engine.stop() }
    }

    private var progressBar: some View {
        HStack {
            Button {
                engine.stop()
                dismiss()
            } label: {
                Image(systemName: "xmark.circle.fill")
                    .font(.title2)
                    .foregroundStyle(.secondary)
            }
            ProgressView(value: Double(engine.index), total: Double(max(engine.total, 1)))
                .tint(.orange)
            Text("\(engine.index)/\(engine.total)")
                .font(.caption.monospacedDigit())
                .foregroundStyle(.secondary)
        }
    }

    private var phraseDisplay: some View {
        VStack(spacing: 14) {
            if let p = engine.current {
                Text(engine.phase == .english ? p.english : p.spanish)
                    .font(.system(size: 36, weight: .semibold, design: .rounded))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)

                Text(phaseLabel)
                    .font(.caption.smallCaps())
                    .foregroundStyle(.secondary)
            } else {
                Text("Tap play to start").font(.title3).foregroundStyle(.secondary)
            }
        }
    }

    private var phaseLabel: String {
        switch engine.phase {
        case .spanish: return "Listen"
        case .english: return "Meaning"
        case .repeatPrompt: return "Repeat aloud"
        case .gap: return ""
        case .idle: return ""
        }
    }

    private var controls: some View {
        HStack(spacing: 36) {
            Button {
                engine.skip()
            } label: {
                Image(systemName: "forward.fill")
                    .font(.title)
                    .frame(width: 64, height: 64)
                    .foregroundStyle(.primary)
                    .background(.thinMaterial, in: Circle())
            }

            Button {
                engine.isPlaying ? engine.pause() : (engine.current == nil ? engine.start() : engine.resume())
            } label: {
                Image(systemName: engine.isPlaying ? "pause.fill" : "play.fill")
                    .font(.system(size: 38))
                    .frame(width: 88, height: 88)
                    .foregroundStyle(.white)
                    .background(Circle().fill(Color.orange))
            }
        }
    }
}
