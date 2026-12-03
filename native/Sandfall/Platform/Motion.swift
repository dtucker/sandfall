import CoreMotion
import Foundation

/// Reads how far the phone leans left or right, for the tilt levels. Unlike the web version,
/// an app can read the motion sensor without asking permission first.
@MainActor
final class Motion {
    static let shared = Motion()
    private let manager = CMMotionManager()
    private(set) var running = false

    /// Calls `lean` about 60 times a second with the sideways lean in degrees
    /// (positive when the right side of the phone is lower).
    func start(_ lean: @escaping (Double) -> Void) {
        guard !running, manager.isDeviceMotionAvailable else { return }
        running = true
        manager.deviceMotionUpdateInterval = 1.0 / 60.0
        manager.startDeviceMotionUpdates(to: .main) { motion, _ in
            guard let g = motion?.gravity else { return }
            let x = max(-1, min(1, g.x))
            lean(asin(x) * 180 / .pi)
        }
    }

    func stop() {
        guard running else { return }
        running = false
        manager.stopDeviceMotionUpdates()
    }
}

extension Motion {
    /// The tilt level's lean from the phone, -1...1: full at 28 degrees, as the web reads the sensor.
    static func lean(degrees: Double) -> Double { max(-1, min(1, degrees / 28)) }
}
