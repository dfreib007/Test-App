import XCTest
@testable import PhysikCore

final class GraderTests: XCTestCase {
    // MARK: Zahlen

    func testNumberParser() {
        XCTAssertEqual(NumberParser.parse("18"), 18)
        XCTAssertEqual(NumberParser.parse(" 1,2 "), 1.2)
        XCTAssertEqual(NumberParser.parse("1.2"), 1.2)
        XCTAssertEqual(NumberParser.parse("768 000"), 768000)
        XCTAssertEqual(NumberParser.parse("768\u{00A0}000"), 768000)
        XCTAssertEqual(NumberParser.parse("300.000"), 300000)
        XCTAssertEqual(NumberParser.parse("150.000.000"), 150_000_000)
        XCTAssertEqual(NumberParser.parse("1.234,5"), 1234.5)
        XCTAssertEqual(NumberParser.parse("-3,5"), -3.5)
        XCTAssertNil(NumberParser.parse(""))
        XCTAssertNil(NumberParser.parse("abc"))
        XCTAssertNil(NumberParser.parse("1,2,3"))
        XCTAssertNil(NumberParser.parse("1.2.3"))
        XCTAssertNil(NumberParser.parse("18 km/h"))
    }

    private let speed = Question(
        id: "n", topic: "t", type: .numeric, points: 2, prompt: "?",
        parts: [NumericPart(value: 120, unit: "cm", alternatives: [.init(value: 1.2, unit: "m")])],
        units: ["cm", "m"])

    private func numeric(_ text: String, _ unit: String?) -> UserAnswer {
        .numeric([NumericInput(text: text, unit: unit)])
    }

    func testNumericNeedsValueAndUnit() {
        XCTAssertEqual(Grader.grade(speed, answer: numeric("120", "cm")).earned, 2)
        XCTAssertEqual(Grader.grade(speed, answer: numeric("1,2", "m")).earned, 2)
        XCTAssertEqual(Grader.grade(speed, answer: numeric("120", "m")).earned, 0)
        XCTAssertEqual(Grader.grade(speed, answer: numeric("120", nil)).earned, 0)
        XCTAssertEqual(Grader.grade(speed, answer: numeric("", "cm")).earned, 0)
    }

    func testNumericTolerance() {
        XCTAssertEqual(Grader.grade(speed, answer: numeric("121,2", "cm")).earned, 2)
        XCTAssertEqual(Grader.grade(speed, answer: numeric("118,8", "cm")).earned, 2)
        XCTAssertEqual(Grader.grade(speed, answer: numeric("121,3", "cm")).earned, 0)
        XCTAssertEqual(Grader.grade(speed, answer: numeric("118", "cm")).earned, 0)
    }

    func testNumericWithTwoParts() {
        let laser = Question(
            id: "n2", topic: "t", type: .numeric, points: 3, prompt: "?",
            parts: [NumericPart(label: "Strecke", value: 768000, unit: "km"),
                    NumericPart(label: "Tempo", value: 300000, unit: "km/s")],
            units: ["km", "km/s"])
        let half = UserAnswer.numeric([NumericInput(text: "768 000", unit: "km"),
                                       NumericInput(text: "304000", unit: "km/s")])
        let result = Grader.grade(laser, answer: half)
        XCTAssertEqual(result.earned, 1.5)
        XCTAssertEqual(result.parts, [true, false])
    }

    // MARK: Teilpunkte

    func testPartialPointsUseHalfSteps() {
        XCTAssertEqual(Grader.partialPoints(correct: 6, of: 6, max: 2), 2)
        XCTAssertEqual(Grader.partialPoints(correct: 5, of: 6, max: 2), 1.5)
        XCTAssertEqual(Grader.partialPoints(correct: 3, of: 6, max: 2), 1)
        XCTAssertEqual(Grader.partialPoints(correct: 0, of: 6, max: 2), 0)
        XCTAssertEqual(Grader.partialPoints(correct: 4, of: 6, max: 3), 2)
        XCTAssertEqual(Grader.partialPoints(correct: 8, of: 9, max: 4), 3.5)
    }

    func testFullPointsOnlyWhenEverythingIsRight() {
        // 8 von 9 bei 2 Punkten wären gerundet 2,0. Volle Punkte gibt es trotzdem nicht.
        XCTAssertEqual(Grader.partialPoints(correct: 8, of: 9, max: 2), 1.5)
        XCTAssertEqual(Grader.partialPoints(correct: 9, of: 10, max: 1), 0.5)
    }

    // MARK: Lückentext

    func testClozeIgnoresCaseAndSpaces() {
        let question = Question(id: "c", topic: "t", type: .clozeFree, points: 2, prompt: "?",
                                text: "{} und {}", blanks: [["Linse", "Augenlinse"], ["Netzhaut"]])
        XCTAssertEqual(Grader.grade(question, answer: .cloze([" linse ", "NETZHAUT"])).earned, 2)
        XCTAssertEqual(Grader.grade(question, answer: .cloze(["Augenlinse", "Pupille"])).earned, 1)
        XCTAssertEqual(Grader.grade(question, answer: .cloze(["", ""])).earned, 0)
        XCTAssertEqual(Grader.grade(question, answer: .cloze(["Linse"])).parts, [true, false])
    }

    // MARK: Richtig/Falsch

    func testTrueFalseGivesHalfPointPerStatement() {
        let question = Question(id: "tf", topic: "t", type: .trueFalse, points: 3, prompt: "?",
                                statements: [Statement(text: "a", correct: true), Statement(text: "b", correct: false),
                                             Statement(text: "c", correct: true), Statement(text: "d", correct: true),
                                             Statement(text: "e", correct: false), Statement(text: "f", correct: true)])
        let answer = UserAnswer.trueFalse([true, false, false, nil, false, true])
        let result = Grader.grade(question, answer: answer)
        XCTAssertEqual(result.earned, 2)
        XCTAssertEqual(result.parts, [true, true, false, false, true, true])
    }

    // MARK: Zuordnen, Paare, Auswahl

    func testAssign() {
        let question = Question(id: "a", topic: "t", type: .assign, points: 2, prompt: "?",
                                categories: ["Sender", "Empfänger"],
                                items: [AssignItem(text: "Kerze", category: "Sender"),
                                        AssignItem(text: "Auge", category: "Empfänger")])
        XCTAssertEqual(Grader.grade(question, answer: .assign(["Kerze": "Sender", "Auge": "Empfänger"])).earned, 2)
        XCTAssertEqual(Grader.grade(question, answer: .assign(["Kerze": "Sender", "Auge": "Sender"])).earned, 1)
        XCTAssertEqual(Grader.grade(question, answer: .assign(["Kerze": "Sender"])).earned, 1)
    }

    func testMatch() {
        let question = Question(id: "m", topic: "t", type: .match, points: 2, prompt: "?",
                                pairs: [MatchPair(left: "Optik", right: "Licht"), MatchPair(left: "Mechanik", right: "Kräfte"),
                                        MatchPair(left: "Astronomie", right: "Sterne"), MatchPair(left: "Thermodynamik", right: "Wärme")])
        let swapped = UserAnswer.match(["Optik": "Licht", "Mechanik": "Kräfte", "Astronomie": "Wärme", "Thermodynamik": "Sterne"])
        XCTAssertEqual(Grader.grade(question, answer: swapped).earned, 1)
    }

    func testSingleChoiceIsAllOrNothing() {
        let question = Question(id: "s", topic: "t", type: .singleChoice, points: 2, prompt: "?",
                                options: ["a", "b", "c"], correctIndex: 2)
        XCTAssertEqual(Grader.grade(question, answer: .singleChoice(2)).earned, 2)
        XCTAssertEqual(Grader.grade(question, answer: .singleChoice(0)).earned, 0)
    }

    func testWrongAnswerKindScoresZero() {
        let question = Question(id: "s", topic: "t", type: .singleChoice, points: 2, prompt: "?",
                                options: ["a", "b"], correctIndex: 0)
        XCTAssertEqual(Grader.grade(question, answer: .cloze(["a"])).earned, 0)
    }

    // MARK: Reihenfolge

    func testOrderForgivesOneMisplacedStep() {
        let steps = ["A", "B", "C", "D", "E", "F"]
        let question = Question(id: "o", topic: "t", type: .order, points: 3, prompt: "?", sequence: steps)
        XCTAssertEqual(Grader.grade(question, answer: .order(steps)).earned, 3)
        // A ans Ende verschoben: fünf von sechs stehen noch in der richtigen Reihenfolge.
        XCTAssertEqual(Grader.grade(question, answer: .order(["B", "C", "D", "E", "F", "A"])).earned, 2.5)
        XCTAssertEqual(Grader.grade(question, answer: .order(steps.reversed())).earned, 0.5)
    }

    // MARK: Erklärfrage

    func testFreeTextUsesSelfRating() {
        let question = Question(id: "f", topic: "t", type: .freeText, points: 2, prompt: "?", sampleAnswer: "…")
        let pending = Grader.grade(question, answer: .freeText(text: "x", rating: nil))
        XCTAssertTrue(pending.needsSelfRating)
        XCTAssertEqual(pending.earned, 0)
        XCTAssertFalse(pending.isFullyCorrect)
        XCTAssertEqual(Grader.grade(question, answer: .freeText(text: "x", rating: .half)).earned, 1)
        XCTAssertEqual(Grader.grade(question, answer: .freeText(text: "x", rating: .full)).earned, 2)
        XCTAssertEqual(Grader.grade(question, answer: .freeText(text: "x", rating: SelfRating.none)).earned, 0)
    }

    func testAnswerSurvivesEncoding() throws {
        let answers: [UserAnswer] = [
            .numeric([NumericInput(text: "1,2", unit: "m")]), .cloze(["a"]), .trueFalse([true, nil]),
            .assign(["a": "b"]), .match(["a": "b"]), .singleChoice(1), .order(["a", "b"]),
            .freeText(text: "x", rating: .half), .freeText(text: "x", rating: nil),
        ]
        for answer in answers {
            let data = try JSONEncoder().encode(answer)
            XCTAssertEqual(try JSONDecoder().decode(UserAnswer.self, from: data), answer)
        }
    }
}
