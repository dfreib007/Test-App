import XCTest
@testable import PhysikCore

final class ScoringTests: XCTestCase {
    /// Richtwerte laut Briefing für 72 Punkte: 65 / 58 / 47 / 36.
    func testGradeThresholdsFor72Points() {
        XCTAssertEqual(Grade.sehrGut.minimumPoints(of: 72), 65)
        XCTAssertEqual(Grade.gut.minimumPoints(of: 72), 58)
        XCTAssertEqual(Grade.befriedigend.minimumPoints(of: 72), 47)
        XCTAssertEqual(Grade.genuegend.minimumPoints(of: 72), 36)

        XCTAssertEqual(Grade.forPoints(72, of: 72), .sehrGut)
        XCTAssertEqual(Grade.forPoints(65, of: 72), .sehrGut)
        XCTAssertEqual(Grade.forPoints(64.5, of: 72), .gut)
        XCTAssertEqual(Grade.forPoints(58, of: 72), .gut)
        XCTAssertEqual(Grade.forPoints(57.5, of: 72), .befriedigend)
        XCTAssertEqual(Grade.forPoints(47, of: 72), .befriedigend)
        XCTAssertEqual(Grade.forPoints(46.5, of: 72), .genuegend)
        XCTAssertEqual(Grade.forPoints(36, of: 72), .genuegend)
        XCTAssertEqual(Grade.forPoints(35.5, of: 72), .nichtGenuegend)
        XCTAssertEqual(Grade.forPoints(0, of: 72), .nichtGenuegend)
    }

    func testBonusCountsOnTopButIsCapped() {
        let lifted = TestScore(regularPoints: 63.5, bonusPoints: 2, maxPoints: 72)
        XCTAssertEqual(lifted.countedPoints, 65.5)
        XCTAssertEqual(lifted.grade, .sehrGut)

        let capped = TestScore(regularPoints: 71, bonusPoints: 2, maxPoints: 72)
        XCTAssertEqual(capped.countedPoints, 72)
        XCTAssertEqual(capped.percent, 100)
    }

    func testPerfectTestGivesFullScore() throws {
        let catalog = try Catalog.bundled()
        var rng = SeededGenerator(seed: 7)
        let test = TestGenerator.makeTest(from: catalog, using: &rng)
        let score = TestScore.total(test.questions.map { ($0, Grader.grade($0, answer: $0.modelAnswer)) })
        XCTAssertEqual(score.regularPoints, 72)
        XCTAssertEqual(score.bonusPoints, 2)
        XCTAssertEqual(score.maxPoints, 72)
        XCTAssertEqual(score.grade, .sehrGut)
    }

    func testEmptyTestIsNichtGenuegend() throws {
        let catalog = try Catalog.bundled()
        var rng = SeededGenerator(seed: 7)
        let test = TestGenerator.makeTest(from: catalog, using: &rng)
        let score = TestScore.total(test.questions.map { ($0, Grader.grade($0, answer: nil)) })
        XCTAssertEqual(score.countedPoints, 0)
        XCTAssertEqual(score.maxPoints, 72)
        XCTAssertEqual(score.grade, .nichtGenuegend)
    }
}

final class TestGeneratorTests: XCTestCase {
    func testOneQuestionPerSlotInPaperOrder() throws {
        let catalog = try Catalog.bundled()
        var rng = SeededGenerator(seed: 3)
        let test = TestGenerator.makeTest(from: catalog, using: &rng)
        XCTAssertEqual(test.questions.map(\.slot), catalog.slots)
        XCTAssertEqual(catalog.slots.first, "1a")
        XCTAssertEqual(catalog.slots.last, "10b")
        XCTAssertEqual(catalog.slots.count, 36)
    }

    func testTestsDiffer() throws {
        let catalog = try Catalog.bundled()
        var rng = SeededGenerator(seed: 11)
        let tests = (0..<10).map { _ in TestGenerator.makeTest(from: catalog, using: &rng).questions.map(\.id) }
        XCTAssertGreaterThan(Set(tests).count, 5)
    }

    func testWeightsPreferWrongQuestions() throws {
        let catalog = try Catalog.bundled()
        let variants = catalog.variants(forSlot: "1a")
        var rng = SeededGenerator(seed: 5)
        var hits = 0
        for _ in 0..<400 {
            let picked = TestGenerator.pick(from: variants, weights: ["speed-1a-3": 8], using: &rng)
            if picked?.id == "speed-1a-3" { hits += 1 }
        }
        // Neun Varianten: erwartet 8 von 16 = 50 %, ohne Gewicht wären es 11 %.
        XCTAssertGreaterThan(hits, 160)
        XCTAssertLessThan(hits, 260)
    }

    func testPickAvoidsImmediateRepeat() throws {
        let variants = try Catalog.bundled().variants(forSlot: "1a")
        var rng = SeededGenerator(seed: 9)
        for _ in 0..<50 {
            XCTAssertNotEqual(TestGenerator.pick(from: variants, excluding: "speed-1a-1", using: &rng)?.id, "speed-1a-1")
        }
        let single = [variants[0]]
        XCTAssertEqual(TestGenerator.pick(from: single, excluding: variants[0].id, using: &rng)?.id, variants[0].id)
        XCTAssertNil(TestGenerator.pick(from: [], using: &rng))
    }

    func testErrorTrainingWeights() {
        var progress = QuestionProgress()
        XCTAssertFalse(progress.needsTraining)
        progress.record(correct: false)
        XCTAssertEqual(progress.weight, 3)
        XCTAssertTrue(progress.needsTraining)
        progress.record(correct: true)
        XCTAssertEqual(progress.weight, 3, "einmal richtig reicht noch nicht")
        XCTAssertTrue(progress.isMastered)
        progress.record(correct: true)
        XCTAssertEqual(progress.weight, 1)
        XCTAssertFalse(progress.needsTraining)

        for _ in 0..<10 { progress.record(correct: false) }
        XCTAssertEqual(progress.weight, QuestionProgress.maxWeight)
        XCTAssertFalse(progress.isMastered)
        XCTAssertEqual(progress.attempts, 13)
        XCTAssertEqual(progress.correctCount, 2)
    }
}
