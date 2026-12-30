import SwiftUI

nonisolated enum ServerCase {
  static var outline: Path {
    let top = Isometric.roundedSquare(half: ServerMeasure.halfWidth, corner: 12)
    let bottom = top.offsetBy(dx: 0, dy: ServerMeasure.depth)
    let bounds = top.boundingRect
    let middle = Path(
      CGRect(x: bounds.minX, y: bounds.midY, width: bounds.width, height: ServerMeasure.depth))
    return top.union(middle).union(bottom)
  }
}
