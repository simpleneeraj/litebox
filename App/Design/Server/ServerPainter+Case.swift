import SwiftUI

extension ServerPainter {
  func paintShadow() {
    var shadow = context
    shadow.addFilter(.shadow(color: Color(.serverShadow), radius: 8, y: 12))
    shadow.fill(caseOutline, with: .color(Color(.serverFrontShade)))
  }

  func paintCase() {
    let half = ServerMeasure.halfWidth
    let depth = ServerMeasure.depth
    fill(Isometric.front(-90...90, below: 0...depth), from: .serverFront, to: .serverFrontShade)
    fill(Isometric.side(-90...90, below: 0...depth), from: .serverSide, to: .serverSideShade)
    fill(
      Isometric.polygon([
        Isometric.point(90, half), Isometric.point(half, 90),
        Isometric.point(half, 90, -depth), Isometric.point(90, half, -depth),
      ]), .serverShine)
    stroke(caseOutline, edge, width: 1)
  }

  func paintTop() {
    let rim = Isometric.roundedSquare(half: ServerMeasure.halfWidth, corner: 12)
    fill(rim, from: .serverTop, to: .serverTopShade)
    stroke(rim, edge, width: 1.1)
    stroke(Isometric.roundedSquare(half: 97, corner: 11), .serverShine, width: 0.6)
    paintScrews()
    paintWell()
  }

  private var caseOutline: Path {
    let top = Isometric.roundedSquare(half: ServerMeasure.halfWidth, corner: 12)
    let bottom = top.offsetBy(dx: 0, dy: ServerMeasure.depth)
    let bounds = top.boundingRect
    let middle = Path(
      CGRect(x: bounds.minX, y: bounds.midY, width: bounds.width, height: ServerMeasure.depth))
    return top.union(middle).union(bottom)
  }

  private func paintScrews() {
    for (x, y) in [(-91.0, -91.0), (91, -91), (91, 91), (-91, 91)] {
      let centre = Isometric.point(x, y)
      let screw = Path(ellipseIn: CGRect(x: centre.x - 2.6, y: centre.y - 1.5, width: 5.2, height: 3))
      fill(screw, .serverSlot, line: .serverEdge, width: 0.5)
    }
  }

  private func paintWell() {
    let half = ServerMeasure.innerHalfWidth
    let depth = ServerMeasure.innerDepth
    fill(
      Isometric.flat(CGRect(x: -half, y: -half, width: 2 * half, height: 2 * half)), floor,
      line: edge, width: 0.8)
    fill(
      Isometric.side(-half...half, below: 0...depth, at: -half), .serverInnerWallShade,
      line: .serverEdge, width: 0.6)
    fill(
      Isometric.front(-half...half, below: 0...depth, at: -half), .serverInnerWall,
      line: .serverEdge, width: 0.6)
  }

  private var floor: ColorResource {
    if light == .blocked { return .attention }
    return isHighlighted ? .selection : .serverFloor
  }
}
