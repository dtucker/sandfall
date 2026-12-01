import UIKit
import CoreHaptics

/// The game asks for haptics by name; these are the iPhone's own feedback patterns for each.
/// It also streams how much sand is flowing (0...1), which plays as a soft continuous rumble
/// through Core Haptics, so you can feel the sand pour.
@MainActor
final class Haptics {
    private let selection = UISelectionFeedbackGenerator()
    private let light = UIImpactFeedbackGenerator(style: .light)
    private let medium = UIImpactFeedbackGenerator(style: .medium)
    private let notice = UINotificationFeedbackGenerator()

    func play(_ kind: String) {
        switch kind {
        case "tick":    selection.selectionChanged()            // a pot crossing into a new cell, a button
        case "medium":  medium.impactOccurred()                 // a jar filled
        case "success": notice.notificationOccurred(.success)   // a picture finished
        case "warn":    notice.notificationOccurred(.warning)   // blocked, or a pot broke
        default:        light.impactOccurred()
        }
    }

    // MARK: - The sand flowing

    private var engine: CHHapticEngine?
    private var player: CHHapticAdvancedPatternPlayer?
    private var playing = false
    private let supported = CHHapticEngine.capabilitiesForHardware().supportsHaptics

    /// 0 stops the rumble; anything above sets how strong it is.
    func flow(_ amount: Double) {
        guard supported else { return }
        let v = max(0, min(1, amount))
        if v < 0.02 { stopFlow(); return }
        do {
            try startFlowIfNeeded()
            // a gentle, slightly gritty texture: never strong enough to be annoying
            let intensity = CHHapticDynamicParameter(parameterID: .hapticIntensityControl, value: Float(0.18 + 0.42 * v), relativeTime: 0)
            let sharpness = CHHapticDynamicParameter(parameterID: .hapticSharpnessControl, value: Float(0.25 + 0.25 * v), relativeTime: 0)
            try player?.sendParameters([intensity, sharpness], atTime: CHHapticTimeImmediate)
        } catch {
            stopFlow()
        }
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
            e.stoppedHandler = { [weak self] _ in Task { @MainActor in self?.playing = false } }
            e.resetHandler = { [weak self] in Task { @MainActor in self?.engine = nil; self?.player = nil; self?.playing = false } }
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
