/// The sand's dice: mulberry32, exactly as the web version's `mulberry32` / `simRand` (docs/DATA.md).
public struct SimRandom: Sendable {
    public private(set) var state: UInt32
    public init(seed: UInt32) { state = seed }
    /// The next number in [0, 1).
    public mutating func next() -> Double {
        state = state &+ 0x6D2B_79F5
        let a = state
        var t = (a ^ (a >> 15)) &* (1 | a)
        t = (t &+ ((t ^ (t >> 7)) &* (61 | t))) ^ t
        return Double(t ^ (t >> 14)) / 4_294_967_296
    }
}
