import CoreHaptics
import QuartzCore
import UIKit

/// The game's taps, the iPhone's own feedback patterns for each (from the wrapper app, ios-wrapper/), and how much
/// sand is flowing (0...1) as a soft continuous rumble through Core Haptics, so you can feel the sand pour.
/// Off, gentle (the default) or strong (`Settings.hapticStrength`).
@MainActor
final class Haptics {
    static let shared = Haptics()
    enum Kind: String { case tick, light, medium, success, warn }
    private var lastTick = 0.0

    func play(_ kind: Kind) {
        guard Settings.hapticStrength != .off else { return }
        // ticks (a pot crossing a cell) come at most every 45 ms, as on the web
        if kind == .tick { let t = CACurrentMediaTime(); if t - lastTick < 0.045 { return }; lastTick = t }
        play(kind.rawValue)
    }

    private let selection = UISelectionFeedbackGenerator()
    private let light = UIImpactFeedbackGenerator(style: .light)
    private let medium = UIImpactFeedbackGenerator(style: .medium)
    private let notice = UINotificationFeedbackGenerator()

    private var gentle: Bool { Settings.hapticStrength == .gentle }

    private func play(_ kind: String) {
        switch kind {
        case "tick":    selection.selectionChanged()            // a pot crossing into a new cell, a button
        case "medium":  medium.impactOccurred(intensity: gentle ? 0.6 : 1)   // a jar filled
        case "success": notice.notificationOccurred(.success)   // a picture finished
        case "warn":                                            // blocked, or a pot broke
            // Gentle: a soft single tap (Dan: the warning buzz on a blocked pot felt really strong)
            if gentle { medium.impactOccurred(intensity: 0.45) } else { notice.notificationOccurred(.warning) }
        default:        light.impactOccurred(intensity: gentle ? 0.6 : 1)
        }
    }

    // MARK: - The sand flowing

    private var engine: CHHapticEngine?
    private var player: CHHapticAdvancedPatternPlayer?
    private var playing = false
    private var flowLast = -1.0, flowT = 0.0
    private let supported = CHHapticEngine.capabilitiesForHardware().supportsHaptics

    /// 0 stops the rumble; anything above sets how strong it is.
    func flow(_ amount: Double) {
        guard supported else { return }
        // steps of 5%, at most every 90 ms, as the web sends them
        let strength = Settings.hapticStrength
        let v = strength != .off ? (max(0, min(1, amount)) * 20).rounded() / 20 : 0
        let t = CACurrentMediaTime()
        if v == flowLast || (v > 0 && flowLast > 0 && t - flowT < 0.09) { return }
        flowLast = v; flowT = t
        if v < 0.02 { stopFlow(); return }
        do {
            try startFlowIfNeeded()
            // Strong: a slightly gritty texture. Gentle (the default): about half as strong and rounder, a soft hum
            let gentle = strength == .gentle
            let intensity = CHHapticDynamicParameter(parameterID: .hapticIntensityControl,
                                                     value: Float(gentle ? 0.1 + 0.2 * v : 0.18 + 0.42 * v), relativeTime: 0)
            let sharpness = CHHapticDynamicParameter(parameterID: .hapticSharpnessControl,
                                                     value: Float(gentle ? 0.08 + 0.1 * v : 0.25 + 0.25 * v), relativeTime: 0)
            try player?.sendParameters([intensity, sharpness], atTime: CHHapticTimeImmediate)
        } catch {
            stopFlow()
        }
    }

    /// Handlers iOS calls on its own queue, so they're made outside the main actor and hop back to it.
    nonisolated private static func watch(_ e: CHHapticEngine, _ h: Haptics) {
        let w = WeakHaptics(h: h)
        e.stoppedHandler = { _ in Task { @MainActor in w.h?.playing = false } }
        e.resetHandler = { Task { @MainActor in w.h?.engine = nil; w.h?.player = nil; w.h?.playing = false } }
    }

    func stopFlow() {
        guard playing else { return }
        playing = false
        try? player?.stop(atTime: CHHapticTimeImmediate)
    }

    private func startFlowIfNeeded() throws {
        if engine == nil {
            let e = try CHHapticEngine()
            e.playsHapticsOnly = true
            e.isAutoShutdownEnabled = true
            // if iOS stops or resets the engine (a call, the app going to the background), start fresh next time
            Self.watch(e, self)
            engine = e
        }
        guard let engine else { return }
        try engine.start()
        if player == nil {
            // one long continuous event, looped; its strength is steered live by flow(_:)
            let event = CHHapticEvent(eventType: .hapticContinuous, parameters: [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: 1),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.4),
            ], relativeTime: 0, duration: 30)
            let p = try engine.makeAdvancedPlayer(with: CHHapticPattern(events: [event], parameters: []))
            p.loopEnabled = true
            player = p
        }
        if !playing {
            try player?.start(atTime: CHHapticTimeImmediate)
            playing = true
        }
    }
}

private struct WeakHaptics: @unchecked Sendable { weak var h: Haptics? }
