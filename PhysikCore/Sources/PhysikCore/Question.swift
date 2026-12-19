import Foundation

/// Fragetypen laut Briefing. `order` ist die Sortier-Aufgabe (z. B. Protokoll-Reihenfolge).
public enum QuestionType: String, Codable, Sendable, CaseIterable {
    case numeric
    case cloze
    case clozeFree = "cloze_free"
    case trueFalse = "true_false"
    case assign
    case match
    case singleChoice = "single_choice"
    case freeText = "free_text"
    case order
    case diagram
}

/// Ein Teilergebnis einer Rechenaufgabe (Zahl + Einheit).
public struct NumericPart: Codable, Equatable, Sendable {
    public struct Alternative: Codable, Equatable, Sendable {
        public var value: Double
        public var unit: String
        public init(value: Double, unit: String) {
            self.value = value
            self.unit = unit
        }
    }

    /// Beschriftung des Eingabefelds, z. B. „Gesamtstrecke“. Bei nur einem Teil meist leer.
    public var label: String?
    public var value: Double
    public var unit: String
    /// Relative Toleranz, Standard 1 %.
    public var tolerance: Double?
    /// Gleichwertige Ergebnisse in anderer Einheit, z. B. 120 cm = 1,2 m.
    public var alternatives: [Alternative]?

    public init(label: String? = nil, value: Double, unit: String, tolerance: Double? = nil,
                alternatives: [Alternative]? = nil) {
        self.label = label
        self.value = value
        self.unit = unit
        self.tolerance = tolerance
        self.alternatives = alternatives
    }

    public static let defaultTolerance = 0.01

    /// Alle akzeptierten (Wert, Einheit)-Kombinationen.
    public var accepted: [Alternative] {
        [Alternative(value: value, unit: unit)] + (alternatives ?? [])
    }
}

public struct Statement: Codable, Equatable, Sendable {
    public var text: String
    public var correct: Bool
    public init(text: String, correct: Bool) {
        self.text = text
        self.correct = correct
    }
}

public struct AssignItem: Codable, Equatable, Sendable {
    public var text: String
    public var category: String
    public init(text: String, category: String) {
        self.text = text
        self.category = category
    }
}

public struct MatchPair: Codable, Equatable, Sendable {
    public var left: String
    public var right: String
    public init(left: String, right: String) {
        self.left = left
        self.right = right
    }
}

/// Zeichnung zu einer Aufgabe. Die Zeichnung selbst macht die App (Canvas),
/// die Geometrie und die Lösung kommen aus dem Core.
public struct Diagram: Codable, Equatable, Sendable {
    public enum Kind: String, Codable, Sendable {
        case shadow
        case moon
        case irradiation
    }

    public enum Subtype: String, Codable, Sendable {
        case assign
        case singleChoice = "single_choice"
    }

    public var kind: Kind
    public var subtype: Subtype
    /// Nur `shadow`: Lampen, Hindernis, Schirm und Punkte.
    public var scene: ShadowScene?
    /// Nur `moon`: nummerierte Mondpositionen.
    public var positions: [MoonPosition]?

    public init(kind: Kind, subtype: Subtype = .assign, scene: ShadowScene? = nil,
                positions: [MoonPosition]? = nil) {
        self.kind = kind
        self.subtype = subtype
        self.scene = scene
        self.positions = positions
    }
}

public struct Question: Codable, Identifiable, Equatable, Sendable {
    public var id: String
    public var topic: String
    /// Platz im Probetest, z. B. „1a“. Fragen mit gleichem Slot sind Varianten.
    /// Ohne Slot kommt die Frage nur im Übungsmodus vor.
    public var slot: String?
    public var type: QuestionType
    public var points: Double
    public var bonus: Bool?
    public var prompt: String
    /// Erklärung, die erst nach der Abgabe gezeigt wird.
    public var explanation: String?

    // numeric
    public var parts: [NumericPart]?
    public var units: [String]?
    // cloze / cloze_free: Lücken sind im Text mit `{}` markiert.
    public var text: String?
    public var blanks: [[String]]?
    public var wordBank: [String]?
    // true_false
    public var statements: [Statement]?
    // assign
    public var categories: [String]?
    public var items: [AssignItem]?
    // match
    public var pairs: [MatchPair]?
    // single_choice
    public var options: [String]?
    public var correctIndex: Int?
    // free_text
    public var sampleAnswer: String?
    public var keywords: [String]?
    // order
    public var sequence: [String]?
    // diagram
    public var diagram: Diagram?

    public init(id: String, topic: String, slot: String? = nil, type: QuestionType, points: Double,
                bonus: Bool? = nil, prompt: String, explanation: String? = nil,
                parts: [NumericPart]? = nil, units: [String]? = nil,
                text: String? = nil, blanks: [[String]]? = nil, wordBank: [String]? = nil,
                statements: [Statement]? = nil,
                categories: [String]? = nil, items: [AssignItem]? = nil,
                pairs: [MatchPair]? = nil,
                options: [String]? = nil, correctIndex: Int? = nil,
                sampleAnswer: String? = nil, keywords: [String]? = nil,
                sequence: [String]? = nil,
                diagram: Diagram? = nil) {
        self.id = id
        self.topic = topic
        self.slot = slot
        self.type = type
        self.points = points
        self.bonus = bonus
        self.prompt = prompt
        self.explanation = explanation
        self.parts = parts
        self.units = units
        self.text = text
        self.blanks = blanks
        self.wordBank = wordBank
        self.statements = statements
        self.categories = categories
        self.items = items
        self.pairs = pairs
        self.options = options
        self.correctIndex = correctIndex
        self.sampleAnswer = sampleAnswer
        self.keywords = keywords
        self.sequence = sequence
        self.diagram = diagram
    }

    public static let blankMarker = "{}"

    public var isBonus: Bool { bonus ?? false }

    /// Typ, nach dem geantwortet und ausgewertet wird. Bei `diagram` der Untertyp.
    public var effectiveType: QuestionType {
        guard type == .diagram else { return type }
        switch diagram?.subtype {
        case .singleChoice: return .singleChoice
        default: return .assign
        }
    }

    /// Anzahl der Lücken im Lückentext.
    public var blankCount: Int {
        guard let text else { return 0 }
        return text.components(separatedBy: Question.blankMarker).count - 1
    }

    /// Kategorien und richtige Zuordnung einer Zuordnungsaufgabe.
    /// Bei Schatten- und Mond-Zeichnungen wird die Lösung aus der Geometrie berechnet.
    public var assignSpec: AssignSpec? {
        guard effectiveType == .assign else { return nil }
        if type == .diagram, let diagram {
            switch diagram.kind {
            case .shadow:
                guard let scene = diagram.scene else { return nil }
                return AssignSpec(
                    categories: scene.visibilityLabels,
                    items: scene.points.map {
                        AssignItem(text: $0.name, category: scene.visibilityLabel(at: $0.position))
                    })
            case .moon:
                guard let positions = diagram.positions else { return nil }
                return AssignSpec(
                    categories: MoonPhase.allCases.map(\.title),
                    items: positions.map {
                        AssignItem(text: $0.label, category: MoonPhase.at(angle: $0.angle).title)
                    })
            case .irradiation:
                break
            }
        }
        guard let categories, let items else { return nil }
        return AssignSpec(categories: categories, items: items)
    }
}

public struct AssignSpec: Equatable, Sendable {
    public var categories: [String]
    public var items: [AssignItem]

    public var solution: [String: String] {
        Dictionary(items.map { ($0.text, $0.category) }, uniquingKeysWith: { first, _ in first })
    }
}
