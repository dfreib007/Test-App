import Foundation

/// Österreichische Schulnoten.
public enum Grade: Int, Codable, Sendable, CaseIterable {
    case sehrGut = 1
    case gut
    case befriedigend
    case genuegend
    case nichtGenuegend

    public var title: String {
        switch self {
        case .sehrGut: return "Sehr gut"
        case .gut: return "Gut"
        case .befriedigend: return "Befriedigend"
        case .genuegend: return "Genügend"
        case .nichtGenuegend: return "Nicht genügend"
        }
    }

    /// Mindestanteil der Gesamtpunkte in Prozent.
    public var minimumPercent: Double {
        switch self {
        case .sehrGut: return 90
        case .gut: return 80
        case .befriedigend: return 65
        case .genuegend: return 50
        case .nichtGenuegend: return 0
        }
    }

    public static func forPoints(_ points: Double, of maxPoints: Double) -> Grade {
        guard maxPoints > 0 else { return .nichtGenuegend }
        return allCases.first { points * 100 >= $0.minimumPercent * maxPoints - 1e-9 } ?? .nichtGenuegend
    }

    /// Punkte, die man für diese Note mindestens braucht (auf halbe Punkte aufgerundet).
    public func minimumPoints(of maxPoints: Double) -> Double {
        (minimumPercent / 100 * maxPoints * 2 - 1e-9).rounded(.up) / 2
    }
}

public struct TestScore: Equatable, Codable, Sendable {
    /// Punkte aus den normalen Aufgaben.
    public var regularPoints: Double
    /// Punkte aus den Bonusaufgaben.
    public var bonusPoints: Double
    /// Gesamtpunkte ohne Bonus (72).
    public var maxPoints: Double

    public init(regularPoints: Double, bonusPoints: Double, maxPoints: Double) {
        self.regularPoints = regularPoints
        self.bonusPoints = bonusPoints
        self.maxPoints = maxPoints
    }

    /// Bonus zählt obendrauf, mehr als die Gesamtpunkte gibt es aber nicht.
    public var countedPoints: Double { min(regularPoints + bonusPoints, maxPoints) }

    public var percent: Double { maxPoints > 0 ? countedPoints / maxPoints * 100 : 0 }

    public var grade: Grade { Grade.forPoints(countedPoints, of: maxPoints) }

    public static func total(_ results: [(question: Question, result: GradeResult)]) -> TestScore {
        var regular = 0.0, bonus = 0.0, max = 0.0
        for (question, result) in results {
            if question.isBonus {
                bonus += result.earned
            } else {
                regular += result.earned
                max += result.max
            }
        }
        return TestScore(regularPoints: regular, bonusPoints: bonus, maxPoints: max)
    }
}
