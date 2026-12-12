import Foundation

public struct Topic: Codable, Identifiable, Equatable, Sendable {
    public var id: String
    public var title: String
    public init(id: String, title: String) {
        self.id = id
        self.title = title
    }
}

/// Ein Fragenkatalog für einen Test. Neue Tests kommen als weitere JSON-Datei dazu.
public struct Catalog: Codable, Equatable, Sendable {
    public var id: String
    public var title: String
    /// Dauer des Probetests in Minuten.
    public var durationMinutes: Int
    /// Summe der Punkte ohne Bonus.
    public var totalPoints: Double
    public var bonusPoints: Double
    public var topics: [Topic]
    public var questions: [Question]

    public init(id: String, title: String, durationMinutes: Int, totalPoints: Double, bonusPoints: Double,
                topics: [Topic], questions: [Question]) {
        self.id = id
        self.title = title
        self.durationMinutes = durationMinutes
        self.totalPoints = totalPoints
        self.bonusPoints = bonusPoints
        self.topics = topics
        self.questions = questions
    }

    public static func decode(_ data: Data) throws -> Catalog {
        try JSONDecoder().decode(Catalog.self, from: data)
    }

    /// Der mitgelieferte Katalog zum 1. Physik-Test.
    public static func bundled(named name: String = "questions") throws -> Catalog {
        guard let url = Bundle.module.url(forResource: name, withExtension: "json") else {
            throw CatalogError.missingResource(name)
        }
        return try decode(Data(contentsOf: url))
    }

    public func questions(inTopic topicID: String) -> [Question] {
        questions.filter { $0.topic == topicID }
    }

    /// Slots in der Reihenfolge, in der sie im Katalog zum ersten Mal vorkommen.
    public var slots: [String] {
        var seen = Set<String>()
        return questions.compactMap(\.slot).filter { seen.insert($0).inserted }
    }

    public func variants(forSlot slot: String) -> [Question] {
        questions.filter { $0.slot == slot }
    }
}

public enum CatalogError: Error, Equatable {
    case missingResource(String)
}

extension Catalog {
    /// Prüft den Katalog auf Fehler. Leere Liste = alles in Ordnung.
    public func validate() -> [String] {
        var issues: [String] = []
        let topicIDs = Set(topics.map(\.id))

        var seenIDs = Set<String>()
        for question in questions {
            let id = question.id
            if !seenIDs.insert(id).inserted { issues.append("\(id): ID kommt mehrfach vor") }
            if !topicIDs.contains(question.topic) { issues.append("\(id): unbekanntes Thema \(question.topic)") }
            if question.prompt.trimmingCharacters(in: .whitespaces).isEmpty { issues.append("\(id): Angabe fehlt") }
            if question.points <= 0 || (question.points * 2).rounded() != question.points * 2 {
                issues.append("\(id): Punkte müssen positiv und in halben Schritten sein")
            }
            if question.type == .diagram && question.diagram == nil { issues.append("\(id): Zeichnung fehlt") }
            issues += validatePayload(of: question).map { "\(id): \($0)" }
        }

        var regular = 0.0, bonus = 0.0
        for slot in slots {
            let variants = variants(forSlot: slot)
            guard let first = variants.first else { continue }
            if variants.contains(where: { $0.points != first.points }) {
                issues.append("Slot \(slot): Varianten haben verschiedene Punkte")
            }
            if variants.contains(where: { $0.isBonus != first.isBonus }) {
                issues.append("Slot \(slot): Bonus und normale Aufgaben gemischt")
            }
            if first.isBonus { bonus += first.points } else { regular += first.points }
        }
        if regular != totalPoints { issues.append("Punktesumme der Slots ist \(regular), erwartet \(totalPoints)") }
        if bonus != bonusPoints { issues.append("Bonuspunkte der Slots sind \(bonus), erwartet \(bonusPoints)") }
        for question in questions where question.slot == nil && question.isBonus {
            issues.append("\(question.id): Bonusaufgabe ohne Slot")
        }
        return issues
    }

    private func validatePayload(of question: Question) -> [String] {
        var issues: [String] = []
        switch question.effectiveType {
        case .numeric:
            guard let parts = question.parts, !parts.isEmpty, let units = question.units else {
                return ["parts oder units fehlen"]
            }
            if Set(units).count != units.count { issues.append("Einheit doppelt in der Auswahl") }
            for part in parts {
                for accepted in part.accepted where !units.contains(accepted.unit) {
                    issues.append("Einheit \(accepted.unit) fehlt in der Auswahl")
                }
                if (part.tolerance ?? 0) < 0 { issues.append("negative Toleranz") }
            }
            if parts.count > 1 && parts.contains(where: { ($0.label ?? "").isEmpty }) {
                issues.append("mehrere Teilergebnisse brauchen eine Beschriftung")
            }

        case .cloze, .clozeFree:
            guard let blanks = question.blanks, question.text != nil else { return ["text oder blanks fehlen"] }
            if blanks.count != question.blankCount || blanks.isEmpty {
                issues.append("\(question.blankCount) Lücken im Text, aber \(blanks.count) Lösungen")
            }
            if blanks.contains(where: { $0.isEmpty }) { issues.append("Lücke ohne Lösung") }
            if question.effectiveType == .cloze {
                guard let bank = question.wordBank else { return issues + ["wordBank fehlt"] }
                let words = Set(bank.map(Grader.normalize))
                for blank in blanks where !blank.contains(where: { words.contains(Grader.normalize($0)) }) {
                    issues.append("Lösung \(blank.first ?? "?") fehlt in der Wortbox")
                }
            }

        case .trueFalse:
            if (question.statements ?? []).isEmpty { issues.append("statements fehlen") }

        case .assign:
            guard let spec = question.assignSpec else { return ["Kategorien oder Begriffe fehlen"] }
            if spec.categories.count < 2 { issues.append("mindestens zwei Kategorien nötig") }
            if spec.items.isEmpty { issues.append("keine Begriffe") }
            if Set(spec.items.map(\.text)).count != spec.items.count { issues.append("Begriff doppelt") }
            for item in spec.items where !spec.categories.contains(item.category) {
                issues.append("unbekannte Kategorie \(item.category)")
            }

        case .match:
            guard let pairs = question.pairs, pairs.count >= 2 else { return ["mindestens zwei Paare nötig"] }
            if Set(pairs.map(\.left)).count != pairs.count || Set(pairs.map(\.right)).count != pairs.count {
                issues.append("Paar-Einträge müssen eindeutig sein")
            }

        case .singleChoice:
            guard let options = question.options, options.count >= 2, let index = question.correctIndex else {
                return ["options oder correctIndex fehlen"]
            }
            if !options.indices.contains(index) { issues.append("correctIndex außerhalb der Auswahl") }

        case .order:
            guard let sequence = question.sequence, sequence.count >= 2 else { return ["sequence fehlt"] }
            if Set(sequence).count != sequence.count { issues.append("Eintrag doppelt in der Reihenfolge") }

        case .freeText:
            if (question.sampleAnswer ?? "").isEmpty { issues.append("Musterlösung fehlt") }

        case .diagram:
            issues.append("Zeichnung ohne Untertyp")
        }
        return issues
    }
}
