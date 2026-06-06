import Foundation
import AVFoundation
import MediaPlayer
import Combine

/// Drives a hands-free SRS session via AVSpeechSynthesizer.
/// Routes through the audio session so AirPods/CarPlay/Lock Screen controls work.
@MainActor
final class AudioReviewEngine: NSObject, ObservableObject {
    enum Phase: String { case spanish, gap, english, repeatPrompt, idle }

    @Published private(set) var current: Phrase?
    @Published private(set) var phase: Phase = .idle
    @Published private(set) var isPlaying: Bool = false
    @Published private(set) var index: Int = 0
    @Published private(set) var total: Int = 0

    private let synth = AVSpeechSynthesizer()
    private var queue: [Phrase] = []
    private var continuation: CheckedContinuation<Void, Never>?

    private let store = PhraseStore.shared

    override init() {
        super.init()
        synth.delegate = self
        configureAudioSession()
        wireRemoteCommands()
    }

    // MARK: Public

    func start() {
        queue = store.dueNow.isEmpty ? store.phrases : store.dueNow
        total = queue.count
        index = 0
        isPlaying = true
        Task { await runLoop() }
    }

    func pause() {
        isPlaying = false
        synth.pauseSpeaking(at: .immediate)
        updateNowPlaying()
    }

    func resume() {
        guard !isPlaying else { return }
        isPlaying = true
        synth.continueSpeaking()
        updateNowPlaying()
    }

    func skip() {
        synth.stopSpeaking(at: .immediate)
        continuation?.resume()
        continuation = nil
    }

    func stop() {
        isPlaying = false
        synth.stopSpeaking(at: .immediate)
        phase = .idle
        current = nil
        MPNowPlayingInfoCenter.default().nowPlayingInfo = nil
    }

    // MARK: Loop

    private func runLoop() async {
        while isPlaying, index < queue.count {
            let phrase = queue[index]
            current = phrase
            await say(phrase.spanish, lang: "es-MX", phase: .spanish)
            await pauseFor(seconds: 1.2, phase: .gap)
            await say(phrase.english, lang: "en-US", phase: .english)
            await say(phrase.spanish, lang: "es-MX", phase: .repeatPrompt)
            // Optimistic: if the user is in audio mode they engaged with it.
            // Pronunciation drill is the explicit-feedback alternative.
            store.record(phrase, recalled: true)
            index += 1
            updateNowPlaying()
        }
        if index >= queue.count {
            store.markPracticedToday()
        }
        isPlaying = false
        phase = .idle
        current = nil
    }

    private func say(_ text: String, lang: String, phase: Phase) async {
        guard isPlaying else { return }
        self.phase = phase
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = AVSpeechSynthesisVoice(language: lang)
        utterance.rate = AVSpeechUtteranceDefaultSpeechRate * 0.92
        updateNowPlaying()
        await withCheckedContinuation { (cont: CheckedContinuation<Void, Never>) in
            self.continuation = cont
            synth.speak(utterance)
        }
    }

    private func pauseFor(seconds: TimeInterval, phase: Phase) async {
        self.phase = phase
        try? await Task.sleep(nanoseconds: UInt64(seconds * 1_000_000_000))
    }

    // MARK: Audio session

    private func configureAudioSession() {
        let session = AVAudioSession.sharedInstance()
        // .playback so we keep speaking with screen locked + ducking music
        try? session.setCategory(.playback, mode: .spokenAudio, options: [.duckOthers])
        try? session.setActive(true)
    }

    private func wireRemoteCommands() {
        let center = MPRemoteCommandCenter.shared()
        center.playCommand.addTarget { [weak self] _ in self?.resume(); return .success }
        center.pauseCommand.addTarget { [weak self] _ in self?.pause(); return .success }
        center.nextTrackCommand.addTarget { [weak self] _ in self?.skip(); return .success }
    }

    private func updateNowPlaying() {
        guard let phrase = current else { return }
        let info: [String: Any] = [
            MPMediaItemPropertyTitle: phrase.spanish,
            MPMediaItemPropertyArtist: phrase.english,
            MPMediaItemPropertyAlbumTitle: "Parrot Review — \(index + 1)/\(total)",
            MPNowPlayingInfoPropertyPlaybackRate: isPlaying ? 1.0 : 0.0
        ]
        MPNowPlayingInfoCenter.default().nowPlayingInfo = info
    }
}

extension AudioReviewEngine: @preconcurrency AVSpeechSynthesizerDelegate {
    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        continuation?.resume()
        continuation = nil
    }

    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        continuation?.resume()
        continuation = nil
    }
}
