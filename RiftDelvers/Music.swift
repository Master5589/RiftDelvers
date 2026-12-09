import Foundation

/// Chiptune loops, composed and rendered in code like the sound effects: one per biome (by biome id)
/// plus the menu theme. Each is 8 bars that loop seamlessly: notes running past the end wrap to the start.
nonisolated enum MusicSynth {
    static let menu = 7
    static let sampleRate = 22050.0

    private enum Wave { case square, pulse, saw, triangle, sine }

    private struct Theme {
        let bpm: Double
        let root: Int            // MIDI note of the key
        let scale: [Int]         // semitones of the 7 scale degrees
        let chords: [Int]        // scale degree of the chord for each pair of bars
        let lead: Wave, bass: Wave, arp: Wave
        let drums: Int           // 0 none, 1 light, 2 driving
        let bassLine: [Int?]     // per eighth note: degrees above the chord root, nil = rest
        let seed: UInt64         // picks the melody
    }

    private static let minor = [0, 2, 3, 5, 7, 8, 10]
    private static let dorian = [0, 2, 3, 5, 7, 9, 10]
    private static let phrygian = [0, 1, 3, 5, 7, 8, 10]
    private static let harmonicMinor = [0, 2, 3, 5, 7, 8, 11]
    private static let phrygianDominant = [0, 1, 4, 5, 7, 8, 10]

    private static let walk: [Int?] = [0, nil, 0, 4, 0, nil, 7, 4]
    private static let drive: [Int?] = [0, 0, 0, 0, 0, 0, 0, 0]
    private static let sparse: [Int?] = [0, nil, nil, nil, 4, nil, nil, nil]
    private static let gallop: [Int?] = [0, 0, 7, 0, 0, 7, 4, 7]

    private static let themes: [Theme] = [
        // 0 Mossy Crypt: slow and eerie
        Theme(bpm: 96, root: 57, scale: minor, chords: [0, 5, 2, 6], lead: .triangle, bass: .square, arp: .pulse,
              drums: 1, bassLine: walk, seed: 11),
        // 1 Frost Hollow: sparse bells
        Theme(bpm: 84, root: 62, scale: minor, chords: [0, 3, 5, 4], lead: .sine, bass: .triangle, arp: .sine,
              drums: 0, bassLine: sparse, seed: 23),
        // 2 Ember Forge: pounding
        Theme(bpm: 132, root: 52, scale: phrygian, chords: [0, 1, 0, 6], lead: .square, bass: .saw, arp: .pulse,
              drums: 2, bassLine: drive, seed: 37),
        // 3 Rift Core: the finale
        Theme(bpm: 124, root: 61, scale: harmonicMinor, chords: [0, 5, 3, 4], lead: .saw, bass: .square, arp: .pulse,
              drums: 2, bassLine: gallop, seed: 41),
        // 4 Sunken Grotto: watery
        Theme(bpm: 90, root: 55, scale: dorian, chords: [0, 3, 0, 4], lead: .triangle, bass: .triangle, arp: .sine,
              drums: 1, bassLine: walk, seed: 53),
        // 5 Sunscorch Ruins: desert heat
        Theme(bpm: 108, root: 62, scale: phrygianDominant, chords: [0, 1, 6, 0], lead: .pulse, bass: .square, arp: .triangle,
              drums: 1, bassLine: gallop, seed: 67),
        // 6 Storm Spire: fast
        Theme(bpm: 144, root: 59, scale: minor, chords: [0, 5, 6, 4], lead: .square, bass: .saw, arp: .pulse,
              drums: 2, bassLine: drive, seed: 79),
        // 7 Menu: calm
        Theme(bpm: 76, root: 57, scale: dorian, chords: [0, 6, 3, 4], lead: .triangle, bass: .triangle, arp: .sine,
              drums: 0, bassLine: sparse, seed: 97),
    ]

    /// Small local generator so rendering needs nothing from the main actor.
    private struct Rand {
        var s: UInt64
        mutating func next() -> UInt64 {
            s = s &* 6364136223846793005 &+ 1442695040888963407
            return s >> 33
        }
        mutating func unit() -> Double { Double(next() % 1_000_000) / 1_000_000 }
        mutating func pick<T>(_ a: [T]) -> T { a[Int(next() % UInt64(a.count))] }
    }

    /// Mono samples at `sampleRate`.
    static func render(_ id: Int) -> [Float] {
        let t = themes[max(0, min(id, themes.count - 1))]
        let sr = sampleRate
        let sixteenth = 60 / t.bpm / 4
        let n = Int(Double(8 * 16) * sixteenth * sr)
        var out = [Float](repeating: 0, count: n)
        var rng = Rand(s: t.seed)

        func pitch(_ degree: Int, octave: Int) -> Double {
            let o = Int(floor(Double(degree) / 7)), i = ((degree % 7) + 7) % 7
            return Double(t.root + 12 * (o + octave) + t.scale[i])
        }

        func note(_ at: Int, _ len: Double, _ midi: Double, _ wave: Wave, _ vol: Double, decay: Double) {
            let f = 440 * pow(2, (midi - 69) / 12)
            let s0 = Int(Double(at) * sixteenth * sr)
            let count = Int(len * sixteenth * sr)
            let release = 0.012 * sr
            var ph = 0.0
            for i in 0..<count {
                let p = ph - floor(ph)
                ph += f / sr
                let v: Double
                switch wave {
                case .square: v = p < 0.5 ? 1 : -1
                case .pulse: v = p < 0.25 ? 1 : -1
                case .saw: v = 2 * p - 1
                case .triangle: v = 4 * abs(p - 0.5) - 1
                case .sine: v = sin(p * 2 * .pi)
                }
                let tt = Double(i) / sr
                let env = min(1, tt / 0.004) * exp(-tt * decay) * min(1, Double(count - i) / release)
                out[(s0 + i) % n] += Float(v * vol * env)
            }
        }

        func drum(_ at: Int, _ kind: Int) {
            let s0 = Int(Double(at) * sixteenth * sr)
            let dur = [0.16, 0.12, 0.035][kind]
            let count = Int(dur * sr)
            var ph = 0.0, prev = 0.0
            for i in 0..<count {
                let tt = Double(i) / sr
                let noise = rng.unit() * 2 - 1
                let v: Double
                switch kind {
                case 0:   // kick: falling sine thump
                    ph += (45 + 110 * exp(-tt * 30)) / sr
                    v = sin(ph * 2 * .pi) * exp(-tt * 18) * 0.5
                case 1:   // snare: noise with a little body
                    ph += 190 / sr
                    v = (noise * 0.75 + sin(ph * 2 * .pi) * 0.25) * exp(-tt * 26) * 0.22
                default:  // hat: bright noise
                    v = (noise - prev) * exp(-tt * 110) * 0.07
                }
                prev = noise
                out[(s0 + i) % n] += Float(v)
            }
        }

        // A two-bar phrase in scale degrees: (start eighth, degree, length in eighths)
        func phrase() -> [(Int, Int, Int)] {
            var notes: [(Int, Int, Int)] = []
            var deg = rng.pick([0, 2, 4])
            var i = 0
            while i < 16 {
                let strong = i % 4 == 0
                if !strong && rng.unit() < 0.22 { i += 1; continue }
                if strong {
                    let aim = deg + rng.pick([-2, -1, 0, 1, 2])
                    deg = [-3, 0, 2, 4, 7, 9].min { abs($0 - aim) < abs($1 - aim) }!
                } else {
                    deg = max(-2, min(9, deg + rng.pick([-2, -1, -1, 1, 1, 2])))
                }
                let len = min(16 - i, strong ? rng.pick([2, 2, 3, 4]) : rng.pick([1, 1, 2]))
                notes.append((i, deg, len))
                i += len
            }
            return notes
        }
        let a = phrase(), b = phrase()

        let leadDecay = t.lead == .sine ? 4.5 : 1.6
        let arpStep = t.drums == 0 ? 2 : 1
        for pair in 0..<4 {
            let chord = t.chords[pair % t.chords.count]
            let shift = chord > 3 ? chord - 7 : chord      // keep the melody near home
            let bar0 = pair * 2
            // bass
            for bar in bar0..<(bar0 + 2) {
                for (e, off) in t.bassLine.enumerated() {
                    guard let off else { continue }
                    note(bar * 16 + e * 2, 1.8, pitch(chord + off, octave: -1), t.bass, 0.2, decay: 2.5)
                }
            }
            // arpeggio up and down the chord
            let tones = [0, 2, 4, 7, 4, 2]
            var k = 0
            for s in stride(from: bar0 * 16, to: (bar0 + 2) * 16, by: arpStep) {
                note(s, Double(arpStep) * 0.9, pitch(chord + tones[k % tones.count], octave: 0), t.arp, 0.05, decay: 7)
                k += 1
            }
            // lead: A A B A, the last phrase resolving home
            let line = pair == 2 ? b : a
            for (j, (at, deg, len)) in line.enumerated() {
                let last = pair == 3 && j == line.count - 1
                note(bar0 * 16 + at * 2, Double(len * 2) * 0.92, pitch(last ? 0 : deg + shift, octave: 1), t.lead, 0.1, decay: leadDecay)
            }
            // drums
            guard t.drums > 0 else { continue }
            for bar in bar0..<(bar0 + 2) {
                let s = bar * 16
                drum(s, 0)
                if t.drums == 2 { drum(s + 8, 0); drum(s + 4, 1); drum(s + 12, 1) } else { drum(s + 8, 1) }
                for h in stride(from: 0, to: 16, by: 2) { drum(s + h, 2) }
            }
        }

        // leave headroom; the mixer sets the final level
        let peak = out.reduce(0) { max($0, abs($1)) }
        if peak > 0 { let g = 0.8 / peak; for i in 0..<n { out[i] *= g } }
        return out
    }
}
