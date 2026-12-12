import Foundation

public struct GradeResult: Equatable, Sendable {
    public var earned: Double
    public var max: Double
    /// Richtig/falsch je Teil (Lücke, Aussage, Zuordnung, Paar …) in der Reihenfolge der Frage.
    public var parts: [Bool]
    /// Erklärfrage, bei der die Selbstbewertung noch fehlt.
    public var needsSelfRating: Bool

    public init(earned: Double, max: Double, parts: [Bool] = [], needsSelfRating: Bool = false) {
        self.earned = earned
        self.max = max
        self.parts = parts
        self.needsSelfRating = needsSelfRating
    }

    public var isFullyCorrect: Bool { !needsSelfRating && earned >= max }
}

public enum Grader {
    public static func grade(_ question: Question, answer: UserAnswer?) -> GradeResult {
        let max = question.points
        let zero = GradeResult(earned: 0, max: max)

        switch question.effectiveType {
        case .numeric:
            guard let parts = question.parts else { return zero }
            var inputs: [NumericInput] = []
            if case .numeric(let given)? = answer { inputs = given }
            let flags = parts.indices.map { index in
                index < inputs.count && isCorrect(inputs[index], for: parts[index])
            }
            return partial(flags, max: max)

        case .cloze, .clozeFree:
            guard let blanks = question.blanks else { return zero }
            var given: [String] = []
            if case .cloze(let texts)? = answer { given = texts }
            let flags = blanks.indices.map { index -> Bool in
                guard index < given.count else { return false }
                let input = normalize(given[index])
                return !input.isEmpty && blanks[index].contains { normalize($0) == input }
            }
            return partial(flags, max: max)

        case .trueFalse:
            guard let statements = question.statements else { return zero }
            var given: [Bool?] = []
            if case .trueFalse(let values)? = answer { given = values }
            let flags = statements.indices.map { index in
                index < given.count && given[index] == statements[index].correct
            }
            return partial(flags, max: max)

        case .assign:
            guard let spec = question.assignSpec else { return zero }
            var given: [String: String] = [:]
            if case .assign(let map)? = answer { given = map }
            let flags = spec.items.map { given[$0.text] == $0.category }
            return partial(flags, max: max)

        case .match:
            guard let pairs = question.pairs else { return zero }
            var given: [String: String] = [:]
            if case .match(let map)? = answer { given = map }
            let flags = pairs.map { given[$0.left] == $0.right }
            return partial(flags, max: max)

        case .singleChoice:
            guard let correct = question.correctIndex else { return zero }
            var isRight = false
            if case .singleChoice(let index)? = answer { isRight = index == correct }
            return GradeResult(earned: isRight ? max : 0, max: max, parts: [isRight])

        case .order:
            guard let sequence = question.sequence else { return zero }
            var given: [String] = []
            if case .order(let items)? = answer { given = items }
            let flags = sequence.indices.map { $0 < given.count && given[$0] == sequence[$0] }
            // Bewertet wird die längste richtige Teilfolge. Ein einziger verrutschter
            // Schritt kostet so nur einen Teilpunkt und nicht alles dahinter.
            let inOrder = longestCommonSubsequence(sequence, given)
            return GradeResult(earned: partialPoints(correct: inOrder, of: sequence.count, max: max),
                               max: max, parts: flags)

        case .freeText:
            guard case .freeText(_, let rating)? = answer else { return zero }
            guard let rating else { return GradeResult(earned: 0, max: max, needsSelfRating: true) }
            return GradeResult(earned: max * rating.fraction, max: max, parts: [rating == .full])

        case .diagram:
            return zero
        }
    }

    // MARK: - Bausteine

    public static func isCorrect(_ input: NumericInput, for part: NumericPart) -> Bool {
        guard let value = NumberParser.parse(input.text), let unit = input.unit else { return false }
        let tolerance = part.tolerance ?? NumericPart.defaultTolerance
        return part.accepted.contains { accepted in
            accepted.unit == unit && abs(value - accepted.value) <= tolerance * abs(accepted.value) + 1e-9
        }
    }

    /// Vergleich für Lückentexte: Groß-/Kleinschreibung und Leerzeichen am Rand sind egal.
    public static func normalize(_ text: String) -> String {
        text.lowercased()
            .components(separatedBy: .whitespacesAndNewlines)
            .filter { !$0.isEmpty }
            .joined(separator: " ")
    }

    /// Teilpunkte in halben Schritten. Volle Punkte gibt es nur, wenn alles stimmt.
    public static func partialPoints(correct: Int, of total: Int, max: Double) -> Double {
        guard total > 0, correct > 0 else { return 0 }
        if correct >= total { return max }
        let raw = max * Double(correct) / Double(total)
        let rounded = (raw * 2).rounded() / 2
        return Swift.max(0, Swift.min(rounded, max - 0.5))
    }

    private static func partial(_ flags: [Bool], max: Double) -> GradeResult {
        GradeResult(earned: partialPoints(correct: flags.filter { $0 }.count, of: flags.count, max: max),
                    max: max, parts: flags)
    }

    static func longestCommonSubsequence(_ a: [String], _ b: [String]) -> Int {
        guard !a.isEmpty, !b.isEmpty else { return 0 }
        var table = Array(repeating: Array(repeating: 0, count: b.count + 1), count: a.count + 1)
        for i in 1...a.count {
            for j in 1...b.count {
                table[i][j] = a[i - 1] == b[j - 1]
                    ? table[i - 1][j - 1] + 1
                    : Swift.max(table[i - 1][j], table[i][j - 1])
            }
        }
        return table[a.count][b.count]
    }
}

extension Question {
    /// Musterlösung als Antwort. Für die Lösungsanzeige und für Tests.
    public var modelAnswer: UserAnswer? {
        switch effectiveType {
        case .numeric:
            return parts.map { .numeric($0.map { NumericInput(text: String($0.value), unit: $0.unit) }) }
        case .cloze, .clozeFree:
            return blanks.map { .cloze($0.map { $0.first ?? "" }) }
        case .trueFalse:
            return statements.map { .trueFalse($0.map(\.correct)) }
        case .assign:
            return assignSpec.map { .assign($0.solution) }
        case .match:
            return pairs.map { .match(Dictionary($0.map { ($0.left, $0.right) }, uniquingKeysWith: { a, _ in a })) }
        case .singleChoice:
            return correctIndex.map { .singleChoice($0) }
        case .order:
            return sequence.map { .order($0) }
        case .freeText:
            return .freeText(text: sampleAnswer ?? "", rating: .full)
        case .diagram:
            return nil
        }
    }
}
