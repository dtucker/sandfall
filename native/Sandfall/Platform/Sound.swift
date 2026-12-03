import AVFoundation
import os

/// The game's sounds, synthesised like the web version's (`Snd`): short sine and triangle tones with an 8 ms
/// attack and an exponential fade, and a loop of filtered noise for the pouring sand whose volume follows the
/// pour. Ambient audio session: the silent switch mutes it and the player's own music keeps playing.
@MainActor
final class Sound {
    static let shared = Sound()
    private let engine = AVAudioEngine()
    private let synth = Synth()
    private var started = false

    private func start() {
        guard !started, Settings.sound else { return }
        started = true
        // plays with the phone in Silent mode, at the phone's volume, mixing with other audio (Dan, Dec 2026);
        // the Sound switch in Settings turns it off
        try? AVAudioSession.sharedInstance().setCategory(.playback, options: [.mixWithOthers])
        try? AVAudioSession.sharedInstance().setActive(true)
        let fmt = AVAudioFormat(standardFormatWithSampleRate: engine.outputNode.outputFormat(forBus: 0).sampleRate, channels: 1)!
        synth.rate = fmt.sampleRate
        let node = Self.sourceNode(synth, fmt)
        engine.attach(node)
        engine.connect(node, to: engine.mainMixerNode, format: fmt)
        engine.mainMixerNode.outputVolume = 0.6
        try? engine.start()
    }

    /// Built outside the main actor: the render block runs on the audio thread.
    nonisolated private static func sourceNode(_ core: Synth, _ fmt: AVAudioFormat) -> AVAudioSourceNode {
        AVAudioSourceNode(format: fmt) { _, _, frames, abl -> OSStatus in
            let buf = UnsafeMutableAudioBufferListPointer(abl)
            guard let out = buf.first?.mData?.assumingMemoryBound(to: Float.self) else { return noErr }
            core.render(out, Int(frames))
            return noErr
        }
    }

    private let vary = { (f: Double) in f * Double.random(in: 0.95..<1.05) }
    private func tone(_ f: Double, _ dur: Double, _ wave: Synth.Wave, _ vol: Double, after: Double = 0, glide: Double = 0) {
        guard Settings.sound else { return }
        start()
        synth.add(.init(freq: f, glide: glide, dur: dur, wave: wave, vol: vol, delay: after))
    }

    /// Grains drunk this step (smoothed): the hiss rises with the pour, up to 0.16.
    func pour(_ n: Double) {
        guard Settings.sound else { synth.setHiss(0); return }
        if n > 0 { start() }
        synth.setHiss(min(0.16, n * 0.0022))
    }
    func clink() { let f = vary(2350); tone(f, 0.13, .triangle, 0.1); tone(f * 1.5, 0.08, .sine, 0.05) }
    /// A lid thump, then a chime that climbs a step for each jar finished in a row.
    func pop(_ streak: Int) {
        let steps = [0.0, 2, 4, 7, 9, 12, 14, 16], f = 523.25 * pow(2, steps[min(streak, 7)] / 12)
        tone(vary(170), 0.09, .sine, 0.22, glide: 80)
        tone(f, 0.42, .sine, 0.15, after: 0.03); tone(f * 2, 0.25, .sine, 0.05, after: 0.03)
    }
    func blocked() { tone(vary(150), 0.13, .triangle, 0.11, glide: 110) }
    func tick() { tone(vary(1100), 0.035, .triangle, 0.04) }
    func win() { for (i, f) in [523.25, 659.25, 783.99, 1046.5].enumerated() { tone(f, 0.55, .sine, 0.13, after: Double(i) * 0.1) } }
    func star(_ i: Int) { tone([659.25, 783.99, 1046.5][min(i, 2)], 0.32, .triangle, 0.14) }
}

/// The audio thread's side: voices and the hiss, behind a lock.
final class Synth: @unchecked Sendable {
    enum Wave { case sine, triangle }
    struct Voice { var freq: Double, glide: Double, dur: Double, wave: Wave, vol: Double, delay: Double; var t = 0.0, phase = 0.0 }
    private let lock = OSAllocatedUnfairLock()
    private var voices: [Voice] = []
    private var hissTarget = 0.0, hiss = 0.0
    var rate = 48000.0
    // noise -> highpass 1400 Hz -> bandpass 4200 Hz (Q 0.6), as the web's hiss
    private var hp = Biquad(), bp = Biquad(), filtersReady = false
    private var seed: UInt32 = 22222

    func add(_ v: Voice) { lock.lock(); voices.append(v); lock.unlock() }
    func setHiss(_ g: Double) { lock.lock(); hissTarget = g; lock.unlock() }

    func render(_ out: UnsafeMutablePointer<Float>, _ n: Int) {
        lock.lock(); defer { lock.unlock() }
        if !filtersReady { hp.highpass(1400, rate); bp.bandpass(4200, 0.6, rate); filtersReady = true }
        let dt = 1 / rate, k = 1 - exp(-dt / 0.09)
        for i in 0..<n {
            var s = 0.0
            for j in voices.indices {
                var v = voices[j]
                if v.delay > 0 { v.delay -= dt; voices[j] = v; continue }
                // exponential glide and envelope, as WebAudio's exponentialRampToValueAtTime
                let u = min(1, v.t / v.dur)
                let f = v.glide > 0 ? v.freq * pow(v.glide / v.freq, u) : v.freq
                let env = v.t < 0.008 ? 0.0001 * pow(v.vol / 0.0001, v.t / 0.008) : v.vol * pow(0.0001 / v.vol, (v.t - 0.008) / max(0.001, v.dur - 0.008))
                let ph = v.phase
                s += (v.wave == .sine ? sin(2 * .pi * ph) : 4 * abs(ph - (ph + 0.5).rounded(.down)) - 1) * env
                v.phase = (ph + f * dt).truncatingRemainder(dividingBy: 1)
                v.t += dt
                voices[j] = v
            }
            hiss += (hissTarget - hiss) * k
            if hiss > 1e-5 {
                seed = seed &* 1664525 &+ 1013904223
                let noise = Double(seed) / 2147483648 - 1
                s += bp.run(hp.run(noise)) * hiss
            }
            out[i] = Float(max(-1, min(1, s)))
        }
        voices.removeAll { $0.delay <= 0 && $0.t > $0.dur + 0.03 }
    }
}

/// A two-pole filter (RBJ cookbook), as WebAudio's BiquadFilterNode.
struct Biquad {
    var b0 = 1.0, b1 = 0.0, b2 = 0.0, a1 = 0.0, a2 = 0.0, x1 = 0.0, x2 = 0.0, y1 = 0.0, y2 = 0.0
    mutating func highpass(_ f: Double, _ rate: Double) {
        // WebAudio's highpass uses Q = 1 (resonance 0 dB): 1/sqrt(2) gives a flat response
        let w = 2 * .pi * f / rate, a = sin(w) / (2 * 0.7071), c = cos(w), a0 = 1 + a
        b0 = (1 + c) / 2 / a0; b1 = -(1 + c) / a0; b2 = (1 + c) / 2 / a0; a1 = -2 * c / a0; a2 = (1 - a) / a0
    }
    mutating func bandpass(_ f: Double, _ q: Double, _ rate: Double) {
        let w = 2 * .pi * f / rate, a = sin(w) / (2 * q), c = cos(w), a0 = 1 + a
        b0 = a / a0; b1 = 0; b2 = -a / a0; a1 = -2 * c / a0; a2 = (1 - a) / a0
    }
    mutating func run(_ x: Double) -> Double {
        let y = b0 * x + b1 * x1 + b2 * x2 - a1 * y1 - a2 * y2
        x2 = x1; x1 = x; y2 = y1; y1 = y
        return y
    }
}
