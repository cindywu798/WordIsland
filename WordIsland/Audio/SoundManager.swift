import AVFoundation
import Foundation

/// 程序化合成音效引擎（零外部音频资源，与 TTS 及麦克风录音安全协作）
final class SoundManager {
    static let shared = SoundManager()

    var isMuted: Bool {
        get { UserDefaults.standard.bool(forKey: "WordIsland.soundMuted") }
        set { UserDefaults.standard.set(newValue, forKey: "WordIsland.soundMuted") }
    }

    private let engine = AVAudioEngine()
    private let playerNodes: [AVAudioPlayerNode]
    private var nextNodeIndex = 0
    private let audioFormat: AVAudioFormat
    private var isEngineConfigured = false

    private init() {
        self.audioFormat = AVAudioFormat(standardFormatWithSampleRate: 44_100, channels: 1)!
        self.playerNodes = (0..<6).map { _ in AVAudioPlayerNode() }
    }

    /// 麦克风录音前暂停输出引擎，避免音频会话冲突
    func pauseForRecording() {
        if engine.isRunning {
            engine.pause()
        }
    }

    private func configureEngineIfNeeded() {
        guard !isEngineConfigured else { return }

        #if os(iOS)
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playback, mode: .default, options: [.mixWithOthers])
        try? session.setActive(true)
        #endif

        for node in playerNodes {
            engine.attach(node)
            engine.connect(node, to: engine.mainMixerNode, format: audioFormat)
        }

        engine.prepare()
        do {
            try engine.start()
            isEngineConfigured = true
        } catch {
            isEngineConfigured = false
        }
    }

    private func ensureRunning() -> Bool {
        guard !isMuted else { return false }
        if !isEngineConfigured {
            configureEngineIfNeeded()
        }
        if !engine.isRunning {
            #if os(iOS)
            let session = AVAudioSession.sharedInstance()
            try? session.setCategory(.playback, mode: .default, options: [.mixWithOthers])
            try? session.setActive(true)
            #endif
            try? engine.start()
        }
        return engine.isRunning
    }

    private func playTone(
        startFreq: Double,
        endFreq: Double,
        duration: Double,
        volume: Float = 0.22,
        harmonicMix: Double = 0.20
    ) {
        guard ensureRunning() else { return }

        let sampleRate = audioFormat.sampleRate
        let frameCount = AVAudioFrameCount(max(1, Int(sampleRate * duration)))
        guard let buffer = AVAudioPCMBuffer(pcmFormat: audioFormat, frameCapacity: frameCount),
              let channelData = buffer.floatChannelData?[0] else {
            return
        }
        buffer.frameLength = frameCount

        var phase: Double = 0.0
        for i in 0..<Int(frameCount) {
            let t = Double(i) / Double(frameCount)
            let freq = startFreq + (endFreq - startFreq) * t
            phase += (2.0 * Double.pi * freq) / sampleRate

            let attack = min(1.0, t * 24.0)
            let decay = pow(1.0 - t, 1.8)
            let env = attack * decay

            let fundamental = sin(phase)
            let overtone = sin(phase * 2.0) * harmonicMix
            channelData[i] = Float((fundamental + overtone) * env) * volume
        }

        let node = playerNodes[nextNodeIndex]
        nextNodeIndex = (nextNodeIndex + 1) % playerNodes.count
        node.scheduleBuffer(buffer, at: nil, options: [], completionHandler: nil)
        if !node.isPlaying {
            node.play()
        }
    }

    func playTap() {
        playTone(startFreq: 500, endFreq: 680, duration: 0.05, volume: 0.16, harmonicMix: 0.14)
    }

    func playCorrect(combo: Int = 1) {
        let boost = 1.0 + Double(min(max(combo - 1, 0), 6)) * 0.055
        playTone(startFreq: 523.25 * boost, endFreq: 659.25 * boost, duration: 0.11, volume: 0.22)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.065) { [weak self] in
            self?.playTone(startFreq: 783.99 * boost, endFreq: 987.77 * boost, duration: 0.16, volume: 0.24)
        }
    }

    func playWrong() {
        playTone(startFreq: 300, endFreq: 210, duration: 0.17, volume: 0.19, harmonicMix: 0.10)
    }

    func playVictory() {
        let notes: [Double] = [523.25, 659.25, 783.99, 1046.5]
        for (idx, freq) in notes.enumerated() {
            DispatchQueue.main.asyncAfter(deadline: .now() + Double(idx) * 0.09) { [weak self] in
                self?.playTone(startFreq: freq, endFreq: freq * 1.01, duration: 0.23, volume: 0.24)
            }
        }
    }

    func playCoin() {
        playTone(startFreq: 880, endFreq: 1320, duration: 0.09, volume: 0.20, harmonicMix: 0.26)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.07) { [weak self] in
            self?.playTone(startFreq: 1174, endFreq: 1568, duration: 0.14, volume: 0.20, harmonicMix: 0.26)
        }
    }

    func playParrotChirp() {
        playTone(startFreq: 720, endFreq: 1180, duration: 0.08, volume: 0.20, harmonicMix: 0.25)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.085) { [weak self] in
            self?.playTone(startFreq: 920, endFreq: 1340, duration: 0.10, volume: 0.20, harmonicMix: 0.25)
        }
    }

    func playGentleBell() {
        playTone(startFreq: 587.33, endFreq: 587.33, duration: 0.35, volume: 0.18, harmonicMix: 0.15)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) { [weak self] in
            self?.playTone(startFreq: 880.0, endFreq: 880.0, duration: 0.40, volume: 0.18, harmonicMix: 0.15)
        }
    }
}
