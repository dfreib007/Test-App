import XCTest
@testable import PhysikCore

final class GeometryTests: XCTestCase {
    func testSegmentIntersection() {
        let cross = Segment(from: Point(x: 0, y: 0), to: Point(x: 1, y: 1))
        XCTAssertTrue(cross.intersects(Segment(from: Point(x: 0, y: 1), to: Point(x: 1, y: 0))))
        XCTAssertFalse(cross.intersects(Segment(from: Point(x: 2, y: 0), to: Point(x: 3, y: 1))))
        // Berührung am Endpunkt zählt als Schnitt.
        XCTAssertTrue(cross.intersects(Segment(from: Point(x: 1, y: 1), to: Point(x: 2, y: 0))))
        // Parallel nebeneinander.
        XCTAssertFalse(cross.intersects(Segment(from: Point(x: 0, y: 0.5), to: Point(x: 1, y: 1.5))))
    }

    private func shadowQuestion(_ id: String) throws -> Question {
        try XCTUnwrap(try Catalog.bundled().questions.first { $0.id == id })
    }

    /// Lösung laut Briefing: A L1+L2 · B nichts · C nur L1 · D nur L2 · E L1+L2
    func testShadowSolutionFromBriefing() throws {
        let spec = try XCTUnwrap(try shadowQuestion("shadow-5b-1").assignSpec)
        XCTAssertEqual(spec.categories, ["L1 und L2", "nur L1", "nur L2", "kein Licht"])
        XCTAssertEqual(spec.solution, [
            "A": "L1 und L2", "B": "kein Licht", "C": "nur L1", "D": "nur L2", "E": "L1 und L2",
        ])
    }

    func testShadowSceneMatchesBriefingLayout() throws {
        let scene = try XCTUnwrap(try shadowQuestion("shadow-5b-1").diagram?.scene)
        let l1 = try XCTUnwrap(scene.lamps.first { $0.name == "L1" })
        let l2 = try XCTUnwrap(scene.lamps.first { $0.name == "L2" })
        XCTAssertLessThan(l1.position.y, l2.position.y, "L1 ist oben")
        let position = Dictionary(uniqueKeysWithValues: scene.points.map { ($0.name, $0.position) })
        let obstacleX = scene.obstacles[0].from.x
        XCTAssertGreaterThan(position["A"]!.x, l1.position.x)
        XCTAssertLessThan(position["A"]!.x, obstacleX, "A liegt zwischen Lampen und Hindernis")
        for name in ["B", "C", "D", "E"] {
            XCTAssertEqual(position[name]!.x, scene.screen.from.x, "\(name) liegt am Schirm")
        }
        XCTAssertLessThan(position["E"]!.y, position["C"]!.y)
        XCTAssertLessThan(position["C"]!.y, position["B"]!.y)
        XCTAssertLessThan(position["B"]!.y, position["D"]!.y)
    }

    func testShadowVariantsUseEveryKindOfPoint() throws {
        for id in ["shadow-5b-1", "shadow-5b-2", "shadow-5b-3"] {
            let spec = try XCTUnwrap(try shadowQuestion(id).assignSpec)
            XCTAssertEqual(Set(spec.items.map(\.category)), Set(spec.categories), id)
        }
    }

    /// Punkte dürfen nicht knapp an einer Schattengrenze liegen, sonst ist die Zeichnung nicht eindeutig.
    func testShadowPointsAreNotOnABoundary() throws {
        for id in ["shadow-5b-1", "shadow-5b-2", "shadow-5b-3"] {
            let scene = try XCTUnwrap(try shadowQuestion(id).diagram?.scene)
            for point in scene.points {
                let expected = scene.visibleLamps(at: point.position)
                for dy in [-0.04, 0.04] {
                    let moved = Point(x: point.position.x, y: point.position.y + dy)
                    XCTAssertEqual(scene.visibleLamps(at: moved), expected, "\(id) \(point.name)")
                }
            }
        }
    }

    func testMovingTheObstacleChangesTheSolution() throws {
        var scene = try XCTUnwrap(try shadowQuestion("shadow-5b-1").diagram?.scene)
        scene.obstacles = []
        for point in scene.points {
            XCTAssertEqual(scene.visibilityLabel(at: point.position), "L1 und L2")
        }
    }

    /// Lösung laut Briefing: links Neumond, unten zunehmend, rechts Vollmond, oben abnehmend.
    func testMoonPhases() {
        XCTAssertEqual(MoonPhase.at(angle: 180), .neumond)
        XCTAssertEqual(MoonPhase.at(angle: 270), .zunehmenderHalbmond)
        XCTAssertEqual(MoonPhase.at(angle: 0), .vollmond)
        XCTAssertEqual(MoonPhase.at(angle: 360), .vollmond)
        XCTAssertEqual(MoonPhase.at(angle: 90), .abnehmenderHalbmond)
        // Sonne rechts: alles gespiegelt.
        XCTAssertEqual(MoonPhase.at(angle: 0, sunAngle: 0), .neumond)
        XCTAssertEqual(MoonPhase.at(angle: 90, sunAngle: 0), .zunehmenderHalbmond)
    }

    func testMoonQuestionFromBriefing() throws {
        let question = try XCTUnwrap(try Catalog.bundled().questions.first { $0.id == "moon-6a-1" })
        XCTAssertEqual(question.assignSpec?.solution, [
            "1": "Neumond", "2": "zunehmender Halbmond", "3": "Vollmond", "4": "abnehmender Halbmond",
        ])
    }
}
