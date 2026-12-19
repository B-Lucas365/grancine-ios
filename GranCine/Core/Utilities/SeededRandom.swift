struct SeededRandom {
    private var state: UInt32

    init(_ seed: String) {
        var h = UInt32(1_779_033_703) ^ UInt32(truncatingIfNeeded: seed.utf16.count)
        for unit in seed.utf16 {
            h = (h ^ UInt32(unit)) &* 3_432_918_353
            h = (h << 13) | (h >> 19)
        }
        state = h
    }

    mutating func next() -> Double {
        state = state &+ 0x6D2B_79F5
        var t = (state ^ (state >> 15)) &* (1 | state)
        t = (t &+ ((t ^ (t >> 7)) &* (61 | t))) ^ t
        return Double(t ^ (t >> 14)) / 4_294_967_296
    }
}
