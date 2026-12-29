import SwiftUI

nonisolated enum Isometric {
  static func point(_ x: CGFloat, _ y: CGFloat, _ z: CGFloat = 0) -> CGPoint {
    CGPoint(
      x: ServerMeasure.topCentre.x + 0.8 * (x - y),
      y: ServerMeasure.topCentre.y + 0.46 * (x + y) - z)
  }

  static func polygon(_ points: [CGPoint]) -> Path {
    var path = Path()
    path.addLines(points)
    path.closeSubpath()
    return path
  }

  static func flat(_ area: CGRect, height: CGFloat = 0) -> Path {
    polygon([
      point(area.minX, area.minY, height), point(area.maxX, area.minY, height),
      point(area.maxX, area.maxY, height), point(area.minX, area.maxY, height),
    ])
  }

  static func front(
    _ span: ClosedRange<CGFloat>, below: ClosedRange<CGFloat>, at y: CGFloat = ServerMeasure.halfWidth
  ) -> Path {
    polygon([
      point(span.lowerBound, y, -below.lowerBound), point(span.upperBound, y, -below.lowerBound),
      point(span.upperBound, y, -below.upperBound), point(span.lowerBound, y, -below.upperBound),
    ])
  }

  static func side(
    _ span: ClosedRange<CGFloat>, below: ClosedRange<CGFloat>, at x: CGFloat = ServerMeasure.halfWidth
  ) -> Path {
    polygon([
      point(x, span.lowerBound, -below.lowerBound), point(x, span.upperBound, -below.lowerBound),
      point(x, span.upperBound, -below.upperBound), point(x, span.lowerBound, -below.upperBound),
    ])
  }

  static func line(from start: CGPoint, to end: CGPoint, height: CGFloat) -> Path {
    var path = Path()
    path.move(to: point(start.x, start.y, height))
    path.addLine(to: point(end.x, end.y, height))
    return path
  }

  static func roundedSquare(half: CGFloat, corner: CGFloat, height: CGFloat = 0) -> Path {
    let inner = half - corner
    var path = Path()
    path.move(to: point(-inner, -half, height))
    path.addLine(to: point(inner, -half, height))
    path.addQuadCurve(to: point(half, -inner, height), control: point(half, -half, height))
    path.addLine(to: point(half, inner, height))
    path.addQuadCurve(to: point(inner, half, height), control: point(half, half, height))
    path.addLine(to: point(-inner, half, height))
    path.addQuadCurve(to: point(-half, inner, height), control: point(-half, half, height))
    path.addLine(to: point(-half, -inner, height))
    path.addQuadCurve(to: point(-inner, -half, height), control: point(-half, -half, height))
    path.closeSubpath()
    return path
  }
}
