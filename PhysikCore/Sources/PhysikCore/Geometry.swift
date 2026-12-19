import Foundation

/// Punkt in einer Zeichnung. Koordinaten 0…1, x nach rechts, y nach unten (wie am Bildschirm).
public struct Point: Codable, Equatable, Sendable {
    public var x: Double
    public var y: Double
    public init(x: Double, y: Double) {
        self.x = x
        self.y = y
    }
}

public struct Segment: Codable, Equatable, Sendable {
    public var from: Point
    public var to: Point
    public init(from: Point, to: Point) {
        self.from = from
        self.to = to
    }

    /// Schneiden oder berühren sich die beiden Strecken?
    public func intersects(_ other: Segment) -> Bool {
        let d1 = Segment.orientation(other.from, other.to, from)
        let d2 = Segment.orientation(other.from, other.to, to)
        let d3 = Segment.orientation(from, to, other.from)
        let d4 = Segment.orientation(from, to, other.to)

        if ((d1 > 0 && d2 < 0) || (d1 < 0 && d2 > 0)) && ((d3 > 0 && d4 < 0) || (d3 < 0 && d4 > 0)) {
            return true
        }
        if d1 == 0 && Segment.onSegment(other.from, other.to, from) { return true }
        if d2 == 0 && Segment.onSegment(other.from, other.to, to) { return true }
        if d3 == 0 && Segment.onSegment(from, to, other.from) { return true }
        if d4 == 0 && Segment.onSegment(from, to, other.to) { return true }
        return false
    }

    private static func orientation(_ a: Point, _ b: Point, _ c: Point) -> Double {
        let value = (b.x - a.x) * (c.y - a.y) - (b.y - a.y) * (c.x - a.x)
        return abs(value) < 1e-12 ? 0 : value
    }

    private static func onSegment(_ a: Point, _ b: Point, _ p: Point) -> Bool {
        p.x >= min(a.x, b.x) - 1e-12 && p.x <= max(a.x, b.x) + 1e-12
            && p.y >= min(a.y, b.y) - 1e-12 && p.y <= max(a.y, b.y) + 1e-12
    }
}

/// Schatten-Zeichnung: Lampen, Hindernisse, Schirm und benannte Punkte.
public struct ShadowScene: Codable, Equatable, Sendable {
    public struct Lamp: Codable, Equatable, Sendable {
        public var name: String
        public var position: Point
        public init(name: String, position: Point) {
            self.name = name
            self.position = position
        }
    }

    public struct NamedPoint: Codable, Equatable, Sendable {
        public var name: String
        public var position: Point
        public init(name: String, position: Point) {
            self.name = name
            self.position = position
        }
    }

    public var lamps: [Lamp]
    public var obstacles: [Segment]
    /// Der Schirm wird nur gezeichnet, er wirft selbst keinen Schatten.
    public var screen: Segment
    public var points: [NamedPoint]

    public init(lamps: [Lamp], obstacles: [Segment], screen: Segment, points: [NamedPoint]) {
        self.lamps = lamps
        self.obstacles = obstacles
        self.screen = screen
        self.points = points
    }

    public static let noLightLabel = "kein Licht"

    /// Lampen, deren Licht den Punkt erreicht (Strecken-Schnitt-Test gegen alle Hindernisse).
    public func visibleLamps(at point: Point) -> [String] {
        lamps.filter { lamp in
            let ray = Segment(from: lamp.position, to: point)
            return !obstacles.contains { ray.intersects($0) }
        }.map(\.name)
    }

    /// Beschriftung für eine Menge sichtbarer Lampen: „L1 und L2“, „nur L1“, „kein Licht“.
    public func label(forVisible names: [String]) -> String {
        if names.isEmpty { return ShadowScene.noLightLabel }
        if names.count == 1 && lamps.count > 1 { return "nur \(names[0])" }
        return names.joined(separator: " und ")
    }

    public func visibilityLabel(at point: Point) -> String {
        label(forVisible: visibleLamps(at: point))
    }

    /// Alle Antwortmöglichkeiten: alle Lampen, jede einzeln, keine.
    public var visibilityLabels: [String] {
        var labels = [label(forVisible: lamps.map(\.name))]
        if lamps.count > 1 {
            labels += lamps.map { label(forVisible: [$0.name]) }
        }
        labels.append(ShadowScene.noLightLabel)
        return labels
    }
}

public enum MoonPhase: String, Codable, CaseIterable, Sendable {
    case neumond
    case zunehmenderHalbmond
    case vollmond
    case abnehmenderHalbmond

    public var title: String {
        switch self {
        case .neumond: return "Neumond"
        case .zunehmenderHalbmond: return "zunehmender Halbmond"
        case .vollmond: return "Vollmond"
        case .abnehmenderHalbmond: return "abnehmender Halbmond"
        }
    }

    /// Mondphase an einer Bahnposition.
    ///
    /// Winkel in Grad, in der Zeichnung gegen den Uhrzeigersinn gemessen:
    /// 0 = rechts, 90 = oben, 180 = links, 270 = unten. Die Erde steht in der Mitte,
    /// der Mond läuft gegen den Uhrzeigersinn. `sunAngle` ist die Richtung, in der die Sonne steht
    /// (180 = Sonnenlicht kommt von links).
    public static func at(angle: Double, sunAngle: Double = 180) -> MoonPhase {
        var elongation = (angle - sunAngle).truncatingRemainder(dividingBy: 360)
        if elongation < 0 { elongation += 360 }
        switch elongation {
        case 45..<135: return .zunehmenderHalbmond
        case 135..<225: return .vollmond
        case 225..<315: return .abnehmenderHalbmond
        default: return .neumond
        }
    }
}

public struct MoonPosition: Codable, Equatable, Sendable {
    public var label: String
    public var angle: Double
    public init(label: String, angle: Double) {
        self.label = label
        self.angle = angle
    }
}
