/// The open-string pitches of an instrument.
public struct Tuning: Hashable, Codable, Sendable {
    public let name: String
    /// Ordered from the thickest string to the thinnest.
    public let strings: [Pitch]

    public init(name: String, strings: [Pitch]) {
        self.name = name
        self.strings = strings
    }

    init(name: String, midi: [Int]) {
        self.init(name: name, strings: midi.map(Pitch.init(midi:)))
    }

    func transposed(by semitones: Int, name: String) -> Tuning {
        Tuning(name: name, strings: strings.map { $0.transposed(by: semitones) })
    }
}

public enum Instrument: String, CaseIterable, Codable, Identifiable, Sendable {
    case guitar6, bass4, bass5, bass6

    public var id: String { rawValue }

    public var name: String {
        switch self {
        case .guitar6: "Guitar"
        case .bass4: "4-String Bass"
        case .bass5: "5-String Bass"
        case .bass6: "6-String Bass"
        }
    }

    public var stringCount: Int { standardTuning.strings.count }

    public var standardTuning: Tuning {
        let midi = switch self {
        case .guitar6: [40, 45, 50, 55, 59, 64]  // E2 A2 D3 G3 B3 E4
        case .bass4: [28, 33, 38, 43]  // E1 A1 D2 G2
        case .bass5: [23, 28, 33, 38, 43]  // B0 E1 A1 D2 G2
        case .bass6: [23, 28, 33, 38, 43, 48]  // B0 E1 A1 D2 G2 C3
        }
        return Tuning(name: "Standard", midi: midi)
    }

    /// Built-in tunings, standard first.
    public var tunings: [Tuning] {
        let standard = standardTuning
        var result = [
            standard,
            standard.transposed(by: -1, name: "Half Step Down"),
            standard.transposed(by: -2, name: "Full Step Down"),
        ]
        // Drop D lowers the lowest string from E, which only these two have.
        if self == .guitar6 || self == .bass4 {
            let lowered = standard.strings[0].transposed(by: -2)
            result.append(Tuning(name: "Drop D", strings: [lowered] + standard.strings.dropFirst()))
        }
        return result
    }
}
