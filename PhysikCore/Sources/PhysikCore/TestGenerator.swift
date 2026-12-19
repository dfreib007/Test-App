import Foundation

/// Ein zusammengestellter Probetest.
public struct GeneratedTest: Equatable, Sendable {
    public var questions: [Question]
    public var durationMinutes: Int

    public var maxPoints: Double { questions.filter { !$0.isBonus }.reduce(0) { $0 + $1.points } }
    public var bonusPoints: Double { questions.filter(\.isBonus).reduce(0) { $0 + $1.points } }
}

public enum TestGenerator {
    /// Zieht je Slot eine Variante. `weights` (Frage-ID → Gewicht) lässt Fragen,
    /// die zuletzt falsch waren, öfter drankommen. Ohne Eintrag gilt Gewicht 1.
    public static func makeTest<R: RandomNumberGenerator>(
        from catalog: Catalog,
        weights: [String: Double] = [:],
        using rng: inout R
    ) -> GeneratedTest {
        let questions = catalog.slots.compactMap { slot in
            pick(from: catalog.variants(forSlot: slot), weights: weights, using: &rng)
        }
        return GeneratedTest(questions: questions, durationMinutes: catalog.durationMinutes)
    }

    public static func makeTest(from catalog: Catalog, weights: [String: Double] = [:]) -> GeneratedTest {
        var rng = SystemRandomNumberGenerator()
        return makeTest(from: catalog, weights: weights, using: &rng)
    }

    /// Gewichtete Zufallsauswahl. `excluding` verhindert, dass dieselbe Frage zweimal hintereinander kommt.
    public static func pick<R: RandomNumberGenerator>(
        from questions: [Question],
        weights: [String: Double] = [:],
        excluding excludedID: String? = nil,
        using rng: inout R
    ) -> Question? {
        var pool = questions
        if let excludedID, pool.count > 1 { pool.removeAll { $0.id == excludedID } }
        guard !pool.isEmpty else { return nil }

        let poolWeights = pool.map { max(weights[$0.id] ?? 1, 0.01) }
        var remaining = Double.random(in: 0..<poolWeights.reduce(0, +), using: &rng)
        for (question, weight) in zip(pool, poolWeights) {
            remaining -= weight
            if remaining < 0 { return question }
        }
        return pool.last
    }
}

/// Lernstand einer Frage für das Fehlertraining.
public struct QuestionProgress: Codable, Equatable, Sendable {
    public var attempts: Int
    public var correctCount: Int
    /// Richtige Antworten in Folge.
    public var streak: Int
    /// Auswahlgewicht: 1 = normal, höher = kommt öfter dran.
    public var weight: Double

    public init(attempts: Int = 0, correctCount: Int = 0, streak: Int = 0, weight: Double = 1) {
        self.attempts = attempts
        self.correctCount = correctCount
        self.streak = streak
        self.weight = weight
    }

    public static let maxWeight = 8.0

    /// Eine Frage gilt als gekonnt, wenn die letzte Antwort richtig war.
    public var isMastered: Bool { attempts > 0 && streak > 0 }

    /// Braucht noch Übung: zuletzt falsch oder erst einmal wieder richtig.
    public var needsTraining: Bool { weight > 1 }

    /// Falsch: Gewicht steigt. Zweimal richtig in Folge: Gewicht zurück auf 1.
    public mutating func record(correct: Bool) {
        attempts += 1
        if correct {
            correctCount += 1
            streak += 1
            if streak >= 2 { weight = 1 }
        } else {
            streak = 0
            weight = min(weight + 2, QuestionProgress.maxWeight)
        }
    }
}
