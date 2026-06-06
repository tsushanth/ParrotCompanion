import Foundation
import Speech
import AVFoundation

/// On-device Spanish pronunciation scoring via SFSpeechRecognizer.
/// Uses Levenshtein on normalized strings — good enough for short phrases (1-6 words).
/// For full phoneme-level scoring, swap in a Whisper or AzureCognitive prosody model.
@MainActor
final class PronunciationScorer: NSObject, ObservableObject {
    @Published var transcript: String = ""
    @Published var score: Int = 0
    @Published var state: State = .idle

    enum State: String { case idle, listening, scored, denied, error }

    private let recognizer = SFSpeechRecognizer(locale: Locale(identifier: "es-MX"))
    private var task: SFSpeechRecognitionTask?
    private var request: SFSpeechAudioBufferRecognitionRequest?
    private let engine = AVAudioEngine()

    private var target: String = ""

    func requestPermissions() async -> Bool {
        let speech = await withCheckedContinuation { (cont: CheckedContinuation<Bool, Never>) in
            SFSpeechRecognizer.requestAuthorization { cont.resume(returning: $0 == .authorized) }
        }
        let mic = await AVAudioApplication.requestRecordPermission()
        if !speech || !mic { state = .denied }
        return speech && mic
    }

    func start(targetPhrase: String) {
        target = targetPhrase
        transcript = ""
        score = 0

        // Activate a recording-capable session BEFORE touching inputNode.
        // Without this, inputNode.outputFormat returns 0 channels on iOS 17+
        // and installTap asserts: "IsFormatSampleRateAndChannelCountValid(format)".
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playAndRecord, mode: .measurement, options: [.defaultToSpeaker, .allowBluetoothHFP])
            try session.setActive(true, options: .notifyOthersOnDeactivation)
        } catch {
            state = .error
            return
        }

        let node = engine.inputNode
        let format = node.outputFormat(forBus: 0)
        guard format.channelCount > 0, format.sampleRate > 0 else {
            // Simulator without host-mic permission lands here. Avoid the assertion crash.
            state = .error
            return
        }

        let request = SFSpeechAudioBufferRecognitionRequest()
        request.shouldReportPartialResults = true
        request.requiresOnDeviceRecognition = recognizer?.supportsOnDeviceRecognition ?? false
        self.request = request

        node.installTap(onBus: 0, bufferSize: 1024, format: format) { buffer, _ in
            request.append(buffer)
        }

        engine.prepare()
        do {
            try engine.start()
        } catch {
            node.removeTap(onBus: 0)
            state = .error
            return
        }

        state = .listening

        task = recognizer?.recognitionTask(with: request) { [weak self] result, error in
            guard let self else { return }
            if let result {
                Task { @MainActor in self.transcript = result.bestTranscription.formattedString }
            }
            if error != nil || (result?.isFinal ?? false) {
                Task { @MainActor in self.finish() }
            }
        }
    }

    func stop() {
        if engine.isRunning {
            engine.stop()
            engine.inputNode.removeTap(onBus: 0)
        }
        request?.endAudio()
        task?.finish()
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }

    private func finish() {
        stop()
        score = Self.similarity(transcript, target: target)
        state = .scored
    }

    /// 0-100 similarity. Strips accents/punct, lowercase, splits on whitespace.
    /// Word-overlap + Levenshtein blended — survives the synthesizer dropping a leading "¿".
    static func similarity(_ heard: String, target: String) -> Int {
        let h = normalize(heard)
        let t = normalize(target)
        guard !h.isEmpty, !t.isEmpty else { return 0 }
        let lev = levenshtein(h, t)
        let levScore = max(0.0, 1.0 - Double(lev) / Double(max(h.count, t.count)))

        let hWords = Set(h.split(separator: " ").map(String.init))
        let tWords = Set(t.split(separator: " ").map(String.init))
        let overlap = tWords.isEmpty ? 0 : Double(hWords.intersection(tWords).count) / Double(tWords.count)

        return Int((levScore * 0.55 + overlap * 0.45) * 100)
    }

    private static func normalize(_ s: String) -> String {
        s.folding(options: .diacriticInsensitive, locale: .init(identifier: "es"))
            .lowercased()
            .components(separatedBy: CharacterSet.punctuationCharacters).joined()
            .components(separatedBy: .whitespaces).filter { !$0.isEmpty }.joined(separator: " ")
    }

    private static func levenshtein(_ a: String, _ b: String) -> Int {
        let ac = Array(a), bc = Array(b)
        var d = Array(repeating: Array(repeating: 0, count: bc.count + 1), count: ac.count + 1)
        for i in 0...ac.count { d[i][0] = i }
        for j in 0...bc.count { d[0][j] = j }
        for i in 1...ac.count {
            for j in 1...bc.count {
                let cost = ac[i-1] == bc[j-1] ? 0 : 1
                d[i][j] = min(d[i-1][j] + 1, d[i][j-1] + 1, d[i-1][j-1] + cost)
            }
        }
        return d[ac.count][bc.count]
    }
}
