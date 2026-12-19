import XCTest
@testable import PhysikCore

final class CatalogTests: XCTestCase {
    func testBundledCatalogIsValid() throws {
        let catalog = try Catalog.bundled()
        XCTAssertEqual(catalog.validate(), [])
    }

    func testPointsMatchPaperTest() throws {
        let catalog = try Catalog.bundled()
        var rng = SeededGenerator(seed: 1)
        let test = TestGenerator.makeTest(from: catalog, using: &rng)
        XCTAssertEqual(test.maxPoints, 72)
        XCTAssertEqual(test.bonusPoints, 2)
        XCTAssertEqual(test.durationMinutes, 60)
    }

    func testSectionPointsMatchPaperTest() throws {
        let catalog = try Catalog.bundled()
        var sums: [String: Double] = [:]
        for slot in catalog.slots {
            let section = String(slot.prefix { $0.isNumber })
            sums[section, default: 0] += catalog.variants(forSlot: slot)[0].points
        }
        XCTAssertEqual(sums, ["1": 12, "2": 8, "3": 8, "4": 5, "5": 9, "6": 8, "7": 5, "8": 8, "9": 9, "10": 2])
    }

    func testEveryTopicHasQuestions() throws {
        let catalog = try Catalog.bundled()
        for topic in catalog.topics {
            XCTAssertFalse(catalog.questions(inTopic: topic.id).isEmpty, topic.id)
        }
    }

    func testModelAnswerScoresFullPoints() throws {
        let catalog = try Catalog.bundled()
        for question in catalog.questions {
            let result = Grader.grade(question, answer: question.modelAnswer)
            XCTAssertEqual(result.earned, question.points, question.id)
            XCTAssertTrue(result.isFullyCorrect, question.id)
        }
    }

    func testNoAnswerScoresZero() throws {
        let catalog = try Catalog.bundled()
        for question in catalog.questions {
            XCTAssertEqual(Grader.grade(question, answer: nil).earned, 0, question.id)
        }
    }

    /// Jede akzeptierte Alternative muss denselben Wert in anderer Einheit sein.
    func testNumericAlternativesAreConsistent() throws {
        let toBase: [String: Double] = [
            "km/h": 1 / 3.6, "m/s": 1, "km/s": 1000,
            "mm": 0.001, "cm": 0.01, "m": 1, "km": 1000,
            "s": 1, "min": 60, "h": 3600,
        ]
        for question in try Catalog.bundled().questions {
            for part in question.parts ?? [] {
                let base = part.value * toBase[part.unit]!
                for alternative in part.alternatives ?? [] {
                    let other = alternative.value * toBase[alternative.unit]!
                    XCTAssertEqual(other, base, accuracy: abs(base) * 0.005, "\(question.id) \(alternative.unit)")
                }
            }
        }
    }

    func testFormulasAreNotShownInPrompts() throws {
        for question in try Catalog.bundled().questions {
            for formula in ["s : t", "v · t", "s : v", "3,6"] {
                XCTAssertFalse(question.prompt.contains(formula), question.id)
            }
        }
    }

    func testValidationFindsProblems() {
        let broken = Catalog(
            id: "x", title: "x", durationMinutes: 60, totalPoints: 5, bonusPoints: 0,
            topics: [Topic(id: "a", title: "A")],
            questions: [
                Question(id: "q1", topic: "a", slot: "1a", type: .singleChoice, points: 2, prompt: "?",
                         options: ["a", "b"], correctIndex: 5),
                Question(id: "q1", topic: "b", slot: "1a", type: .cloze, points: 1, prompt: "?",
                         text: "{} und {}", blanks: [["x"]], wordBank: ["y"]),
            ])
        let issues = broken.validate()
        XCTAssertTrue(issues.contains { $0.contains("mehrfach") })
        XCTAssertTrue(issues.contains { $0.contains("unbekanntes Thema") })
        XCTAssertTrue(issues.contains { $0.contains("correctIndex") })
        XCTAssertTrue(issues.contains { $0.contains("Lücken") })
        XCTAssertTrue(issues.contains { $0.contains("Wortbox") })
        XCTAssertTrue(issues.contains { $0.contains("verschiedene Punkte") })
        XCTAssertTrue(issues.contains { $0.contains("Punktesumme") })
    }
}

/// Einfacher, wiederholbarer Zufallsgenerator für Tests (SplitMix64).
struct SeededGenerator: RandomNumberGenerator {
    var state: UInt64
    init(seed: UInt64) { state = seed }
    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}
