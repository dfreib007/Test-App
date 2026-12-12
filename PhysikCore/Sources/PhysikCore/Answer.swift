import Foundation

/// Selbstbewertung bei Erklärfragen.
public enum SelfRating: String, Codable, Sendable, CaseIterable {
    case none
    case half
    case full

    public var fraction: Double {
        switch self {
        case .none: return 0
        case .half: return 0.5
        case .full: return 1
        }
    }
}

public struct NumericInput: Codable, Equatable, Sendable {
    /// Eingabe wie getippt, z. B. „1,2“.
    public var text: String
    public var unit: String?
    public init(text: String, unit: String?) {
        self.text = text
        self.unit = unit
    }
}

/// Antwort der Schülerin. Codable, damit die App sie speichern kann.
public enum UserAnswer: Codable, Equatable, Sendable {
    /// Ein Eintrag je Teilergebnis.
    case numeric([NumericInput])
    /// Ein Eintrag je Lücke.
    case cloze([String])
    /// Ein Eintrag je Aussage, `nil` = nicht beantwortet.
    case trueFalse([Bool?])
    /// Begriff → Kategorie.
    case assign([String: String])
    /// Linke Seite → rechte Seite.
    case match([String: String])
    case singleChoice(Int)
    case order([String])
    /// `rating` ist `nil`, solange die Selbstbewertung fehlt.
    case freeText(text: String, rating: SelfRating?)
}

public enum NumberParser {
    /// Liest eine Zahl in deutscher oder englischer Schreibweise.
    /// „1,2“ → 1.2 · „768 000“ → 768000 · „300.000“ → 300000 · „1.5“ → 1.5
    public static func parse(_ raw: String) -> Double? {
        var text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        text = text.replacingOccurrences(of: "−", with: "-")
        text = String(text.unicodeScalars.filter { !CharacterSet.whitespaces.contains($0) && $0 != "'" })
        guard !text.isEmpty else { return nil }

        if text.contains(",") {
            guard text.filter({ $0 == "," }).count == 1 else { return nil }
            text = text.replacingOccurrences(of: ".", with: "")
            text = text.replacingOccurrences(of: ",", with: ".")
        } else if text.contains(".") {
            let unsigned = text.hasPrefix("-") ? String(text.dropFirst()) : text
            let groups = unsigned.split(separator: ".", omittingEmptySubsequences: false)
            let isGrouped = groups.count >= 2
                && (1...3).contains(groups[0].count)
                && groups.dropFirst().allSatisfy { $0.count == 3 }
            if isGrouped {
                text = text.replacingOccurrences(of: ".", with: "")
            } else if groups.count > 2 {
                return nil
            }
        }
        guard text.allSatisfy({ $0.isNumber || $0 == "." || $0 == "-" }) else { return nil }
        guard let value = Double(text), value.isFinite else { return nil }
        return value
    }
}
