enum Rule {
    static func next(_ seconds: Int, focused: Bool) -> Int {
        Int(adjust(Double(seconds), focused: focused))
    }

    static func adjust(_ seconds: Double, focused: Bool, early: Bool = false) -> Double {
        let result = seconds * (focused ? 1.25 : 0.75)
        return max(60, early ? (result * 100).rounded() / 100 : result.rounded(.up))
    }

}

struct Presence {
    private var seen = false
    private var last: Double?
    private var missing: Double?
    mutating func sample(face: Bool, at now: Double) -> Bool {
        if let last, now - last > 5 { missing = nil }
        last = now
        if face {
            seen = true
            missing = nil
        } else if seen && missing == nil {
            missing = now
        }
        return missing.map { now - $0 >= 30 } ?? false
    }
}
