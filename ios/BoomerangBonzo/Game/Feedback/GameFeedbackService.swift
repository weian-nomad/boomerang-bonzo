import AVFoundation
import UIKit

@MainActor
final class GameFeedbackService {
    enum Impact {
        case light
        case soft
        case medium
        case heavy
        case rigid
    }

    enum Sound {
        case aimArmed
        case hit
        case weakpoint
        case catchNormal
        case catchPerfect
        case miss
        case souvenir
        case frenzy

        fileprivate var frequency: Double {
            switch self {
            case .aimArmed: 440
            case .hit: 520
            case .weakpoint: 680
            case .catchNormal: 610
            case .catchPerfect: 880
            case .miss: 150
            case .souvenir: 1_040
            case .frenzy: 760
            }
        }

        fileprivate var duration: TimeInterval {
            switch self {
            case .miss: 0.18
            case .frenzy: 0.28
            default: 0.09
            }
        }
    }

    private let settings: GameSettings
    private let engine = AVAudioEngine()
    private let effectPlayer = AVAudioPlayerNode()
    private let musicPlayer = AVAudioPlayerNode()
    private let light = UIImpactFeedbackGenerator(style: .light)
    private let soft = UIImpactFeedbackGenerator(style: .soft)
    private let medium = UIImpactFeedbackGenerator(style: .medium)
    private let heavy = UIImpactFeedbackGenerator(style: .heavy)
    private let rigid = UIImpactFeedbackGenerator(style: .rigid)
    private var isAudioReady = false

    init(settings: GameSettings) {
        self.settings = settings
        configureAudio()
        prepareHaptics()
    }

    func startMusic() {
        guard
            isAudioReady,
            settings.musicVolume > 0,
            !musicPlayer.isPlaying,
            let buffer = makeMusicBuffer()
        else {
            return
        }
        musicPlayer.volume = Float(settings.musicVolume * 0.22)
        musicPlayer.scheduleBuffer(buffer, at: nil, options: .loops)
        musicPlayer.play()
    }

    func stopMusic() {
        musicPlayer.stop()
    }

    func play(_ sound: Sound, impact: Impact? = nil) {
        if settings.effectsVolume > 0,
           isAudioReady,
           let buffer = makeTone(
               frequency: sound.frequency,
               duration: sound.duration
           ) {
            effectPlayer.volume = Float(settings.effectsVolume * 0.42)
            effectPlayer.scheduleBuffer(buffer)
            if !effectPlayer.isPlaying {
                effectPlayer.play()
            }
        }
        if let impact {
            haptic(impact)
        }
    }

    func haptic(_ impact: Impact) {
        guard settings.hapticsEnabled else { return }
        let generator: UIImpactFeedbackGenerator
        switch impact {
        case .light: generator = light
        case .soft: generator = soft
        case .medium: generator = medium
        case .heavy: generator = heavy
        case .rigid: generator = rigid
        }
        generator.impactOccurred()
        generator.prepare()
    }

    private func configureAudio() {
        let format = AVAudioFormat(
            standardFormatWithSampleRate: 44_100,
            channels: 1
        )
        guard let format else { return }
        engine.attach(effectPlayer)
        engine.attach(musicPlayer)
        engine.connect(effectPlayer, to: engine.mainMixerNode, format: format)
        engine.connect(musicPlayer, to: engine.mainMixerNode, format: format)
        do {
            try engine.start()
            isAudioReady = true
        } catch {
            isAudioReady = false
        }
    }

    private func prepareHaptics() {
        guard settings.hapticsEnabled else { return }
        [light, soft, medium, heavy, rigid].forEach { $0.prepare() }
    }

    private func makeTone(
        frequency: Double,
        duration: TimeInterval
    ) -> AVAudioPCMBuffer? {
        let sampleRate = 44_100.0
        let frames = AVAudioFrameCount(max(1, duration * sampleRate))
        guard
            let format = AVAudioFormat(
                standardFormatWithSampleRate: sampleRate,
                channels: 1
            ),
            let buffer = AVAudioPCMBuffer(
                pcmFormat: format,
                frameCapacity: frames
            ),
            let samples = buffer.floatChannelData?[0]
        else {
            return nil
        }

        buffer.frameLength = frames
        for frame in 0..<Int(frames) {
            let progress = Double(frame) / Double(max(1, Int(frames) - 1))
            let envelope = sin(.pi * progress)
            samples[frame] = Float(
                sin(2 * .pi * frequency * Double(frame) / sampleRate)
                    * envelope
                    * 0.24
            )
        }
        return buffer
    }

    private func makeMusicBuffer() -> AVAudioPCMBuffer? {
        let sampleRate = 44_100.0
        let duration = 4.0
        let frames = AVAudioFrameCount(duration * sampleRate)
        guard
            let format = AVAudioFormat(
                standardFormatWithSampleRate: sampleRate,
                channels: 1
            ),
            let buffer = AVAudioPCMBuffer(
                pcmFormat: format,
                frameCapacity: frames
            ),
            let samples = buffer.floatChannelData?[0]
        else {
            return nil
        }

        let notes = [110.0, 146.83, 164.81, 146.83]
        buffer.frameLength = frames
        for frame in 0..<Int(frames) {
            let time = Double(frame) / sampleRate
            let note = notes[min(notes.count - 1, Int(time))]
            let pulse = 0.5 + 0.5 * sin(.pi * (time.truncatingRemainder(
                dividingBy: 1
            )))
            samples[frame] = Float(
                (
                    sin(2 * .pi * note * time)
                        + 0.3 * sin(2 * .pi * note * 2 * time)
                )
                    * pulse
                    * 0.055
            )
        }
        return buffer
    }
}
