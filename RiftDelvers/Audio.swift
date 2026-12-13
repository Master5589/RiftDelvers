import AVFoundation
import QuartzCore
import UIKit

enum Sfx: CaseIterable {
    case shoot, laser, melee, hit, enemyShoot, explode, coin, energy, hurt, door, select
    case chest, skill, death, portal, roar, buy, error, heal
}

/// Tiny chiptune synthesizer: every sound effect is generated at launch, no audio files needed.
final class Audio: NSObject {
    static let shared = Audio()

    private let engine = AVAudioEngine()
    private var players: [AVAudioPlayerNode] = []
    private var buffers: [Sfx: AVAudioPCMBuffer] = [:]
    private var lastPlay: [Sfx: CFTimeInterval] = [:]
    private var next = 0
    private var started = false
    private let format = AVAudioFormat(standardFormatWithSampleRate: 22050, channels: 1)!

    // Music (see Music.swift): one looping track at a time
    private let musicNode = AVAudioPlayerNode()
    private var musicCache: [Int: AVAudioPCMBuffer] = [:]
    private var rendering: Set<Int> = []
    private var musicTrack: Int?          // what should be playing
    private var musicLoaded: Int?         // what is looping on the node
    private var ducked = false
    private var fadeTimer: Timer?

    func start() {
        guard !started else { return }
        started = true
        try? AVAudioSession.sharedInstance().setCategory(.ambient, mode: .default)
        try? AVAudioSession.sharedInstance().setActive(true)
        for _ in 0..<10 {
            let p = AVAudioPlayerNode()
            engine.attach(p)
            engine.connect(p, to: engine.mainMixerNode, format: format)
            players.append(p)
        }
        engine.attach(musicNode)
        engine.connect(musicNode, to: engine.mainMixerNode, format: format)
        musicNode.volume = 0
        engine.mainMixerNode.outputVolume = 0.6
        let nc = NotificationCenter.default
        // the player started or stopped their own music; a call or headphones stopped the engine
        nc.addObserver(self, selector: #selector(audioChanged), name: AVAudioSession.silenceSecondaryAudioHintNotification, object: nil)
        nc.addObserver(self, selector: #selector(audioChanged), name: UIApplication.didBecomeActiveNotification, object: nil)
        nc.addObserver(self, selector: #selector(audioChanged), name: .AVAudioEngineConfigurationChange, object: engine)
        for s in Sfx.allCases { buffers[s] = synth(s) }
        do {
            try engine.start()
            players.forEach { $0.play() }
        } catch {
            print("Audio engine failed: \(error)")
        }
    }

    func play(_ s: Sfx, volume: Float = 1) {
        guard Save.soundOn, started, let buf = buffers[s] else { return }
        let now = CACurrentMediaTime()
        if let last = lastPlay[s], now - last < 0.05 { return }
        lastPlay[s] = now
        if !engine.isRunning {
            try? engine.start()
            guard engine.isRunning else { return }
        }
        let p = players[next]
        next = (next + 1) % players.count
        p.volume = volume
        p.scheduleBuffer(buf, at: nil, options: .interrupts, completionHandler: nil)
        if !p.isPlaying { p.play() }
    }

    // MARK: Music

    /// Loop a track: a biome id, or MusicSynth.menu.
    func playMusic(_ track: Int) {
        musicTrack = track
        ducked = false
        refreshMusic()
    }

    /// Quieter behind menus that freeze the game (pause, blessing choice...).
    func duckMusic(_ on: Bool) {
        guard ducked != on else { return }
        ducked = on
        if musicLoaded != nil { fade(to: musicVolume, over: 0.25) }
    }

    /// Respects the MUSIC setting, and stays silent while the player listens to their own audio.
    private var musicAllowed: Bool {
        Save.musicOn && !AVAudioSession.sharedInstance().secondaryAudioShouldBeSilencedHint
    }
    private var musicVolume: Float { ducked ? 0.12 : 0.4 }

    @objc private func audioChanged() {
        if !engine.isRunning { musicLoaded = nil }
        refreshMusic()
    }

    func refreshMusic() {
        guard started else { return }
        guard musicAllowed, let track = musicTrack else {
            if musicLoaded != nil { fade(to: 0, over: 0.4) { [weak self] in self?.musicNode.stop(); self?.musicLoaded = nil } }
            return
        }
        if musicLoaded == track && engine.isRunning {
            fade(to: musicVolume, over: 0.4)
            return
        }
        guard let buf = musicCache[track] else { render(track); return }
        if !engine.isRunning {
            try? engine.start()
            guard engine.isRunning else { return }
        }
        let begin = { [weak self] in
            guard let self else { return }
            // something else was asked for while the old track faded out
            guard self.musicTrack == track, self.musicAllowed else { self.musicLoaded = nil; self.refreshMusic(); return }
            // the engine can stop during the fade (a call, a route change, iOS reclaiming audio): playing a node
            // on a stopped engine throws, so restart it or wait for audioChanged to try again
            if !self.engine.isRunning { try? self.engine.start() }
            guard self.engine.isRunning else { self.musicLoaded = nil; return }
            self.musicNode.stop()
            self.musicNode.volume = 0
            self.musicNode.scheduleBuffer(buf, at: nil, options: .loops)
            self.musicNode.play()
            self.musicLoaded = track
            self.fade(to: self.musicVolume, over: 1.2)
        }
        if musicLoaded != nil && musicNode.isPlaying {
            musicLoaded = -1   // switching
            fade(to: 0, over: 0.35, then: begin)
        } else {
            begin()
        }
    }

    private func render(_ track: Int) {
        guard !rendering.contains(track) else { return }
        rendering.insert(track)
        let format = format
        DispatchQueue.global(qos: .userInitiated).async {
            let samples = MusicSynth.render(track)
            DispatchQueue.main.async {
                let b = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(samples.count))!
                b.frameLength = AVAudioFrameCount(samples.count)
                samples.withUnsafeBufferPointer { b.floatChannelData![0].update(from: $0.baseAddress!, count: samples.count) }
                self.rendering.remove(track)
                self.musicCache[track] = b
                if self.musicTrack == track { self.refreshMusic() }
            }
        }
    }

    private func fade(to target: Float, over dur: Double, then done: (() -> Void)? = nil) {
        fadeTimer?.invalidate()
        let from = musicNode.volume
        let t0 = CACurrentMediaTime()
        fadeTimer = Timer.scheduledTimer(withTimeInterval: 1.0 / 30, repeats: true) { [weak self] timer in
            MainActor.assumeIsolated {
                guard let self else { timer.invalidate(); return }
                let f = Float(min(1, (CACurrentMediaTime() - t0) / dur))
                self.musicNode.volume = from + (target - from) * f
                if f >= 1 {
                    timer.invalidate()
                    self.fadeTimer = nil
                    done?()
                }
            }
        }
    }

    // MARK: Synthesis

    private enum Wave { case sine, square, saw, triangle }

    private func tone(_ dur: Double, wave: Wave, vol: Double, noise: Double = 0, hold: Int = 1,
                      freq: (Double) -> Double) -> AVAudioPCMBuffer {
        let sr = format.sampleRate
        let n = Int(dur * sr)
        let b = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(n))!
        b.frameLength = AVAudioFrameCount(n)
        let ch = b.floatChannelData![0]
        var phase = 0.0
        var rng = SeededRNG(seed: 42)
        var held = 0.0
        let attack = 0.004 * sr
        for i in 0..<n {
            let p = Double(i) / Double(n)
            phase += freq(p) / sr
            let ph = phase - floor(phase)
            var s: Double
            switch wave {
            case .sine: s = sin(ph * 2 * .pi)
            case .square: s = ph < 0.5 ? 1 : -1
            case .saw: s = 2 * ph - 1
            case .triangle: s = 4 * abs(ph - 0.5) - 1
            }
            if noise > 0 {
                if i % max(1, hold) == 0 { held = Double.random(in: -1...1, using: &rng) }
                s = s * (1 - noise) + held * noise
            }
            let env = min(1, Double(i) / attack) * pow(1 - p, 2)
            ch[i] = Float(s * env * vol)
        }
        return b
    }

    private func synth(_ s: Sfx) -> AVAudioPCMBuffer {
        switch s {
        case .shoot: return tone(0.08, wave: .square, vol: 0.18, noise: 0.15) { 900 - 600 * $0 }
        case .laser: return tone(0.2, wave: .saw, vol: 0.18) { 1600 - 1400 * $0 }
        case .melee: return tone(0.12, wave: .sine, vol: 0.3, noise: 0.85) { 500 - 400 * $0 }
        case .hit: return tone(0.06, wave: .square, vol: 0.16, noise: 0.5) { 320 - 200 * $0 }
        case .enemyShoot: return tone(0.09, wave: .triangle, vol: 0.16) { 520 - 200 * $0 }
        case .explode: return tone(0.5, wave: .sine, vol: 0.55, noise: 0.95, hold: 7) { 90 - 50 * $0 }
        case .coin: return tone(0.13, wave: .square, vol: 0.12) { $0 < 0.3 ? 988 : 1319 }
        case .energy: return tone(0.08, wave: .sine, vol: 0.16) { 600 + 700 * $0 }
        case .hurt: return tone(0.28, wave: .saw, vol: 0.3, noise: 0.3) { 240 - 170 * $0 }
        case .door: return tone(0.22, wave: .square, vol: 0.22, noise: 0.45, hold: 3) { 130 - 70 * $0 }
        case .select: return tone(0.07, wave: .square, vol: 0.12) { 660 + 330 * $0 }
        case .chest: return tone(0.32, wave: .triangle, vol: 0.25) { $0 < 0.33 ? 523 : ($0 < 0.66 ? 659 : 784) }
        case .skill: return tone(0.28, wave: .saw, vol: 0.2) { 300 + 900 * $0 }
        case .death: return tone(0.18, wave: .square, vol: 0.2, noise: 0.6, hold: 2) { 240 - 190 * $0 }
        case .portal: return tone(0.7, wave: .sine, vol: 0.3) { 200 + 800 * $0 + 40 * sin($0 * 60) }
        case .roar: return tone(0.9, wave: .saw, vol: 0.4, noise: 0.5, hold: 4) { 95 - 45 * $0 }
        case .buy: return tone(0.2, wave: .square, vol: 0.13) { $0 < 0.5 ? 784 : 1175 }
        case .error: return tone(0.16, wave: .square, vol: 0.14) { _ in 140 }
        case .heal: return tone(0.3, wave: .triangle, vol: 0.22) { 400 + 500 * $0 }
        }
    }
}
