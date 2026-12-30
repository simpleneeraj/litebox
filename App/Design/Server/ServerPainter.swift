import LiteboxCore
import SwiftUI

struct ServerPainter {
  let context: GraphicsContext
  let kind: ServiceKind?
  let light: ServerLight
  let isHighlighted: Bool

  func paint() {
    paintShadow()
    paintCase()
    paintFrontPanel()
    paintSidePanel()
    paintTop()
    paintParts()
  }

  func fill(_ path: Path, _ color: ColorResource, line: ColorResource? = nil, width: CGFloat = 0.7) {
    context.fill(path, with: .color(Color(color)))
    if let line { stroke(path, line, width: width) }
  }

  func fill(_ path: Path, from start: ColorResource, to end: ColorResource) {
    let bounds = path.boundingRect
    context.fill(
      path,
      with: .linearGradient(
        Gradient(colors: [Color(start), Color(end)]),
        startPoint: bounds.origin, endPoint: CGPoint(x: bounds.maxX, y: bounds.maxY)))
  }

  func stroke(_ path: Path, _ color: ColorResource, width: CGFloat) {
    context.stroke(path, with: .color(Color(color)), style: StrokeStyle(lineWidth: width, lineJoin: .round))
  }

  var lamp: ColorResource {
    switch light {
    case .off: .serverShine
    case .running: .statusRunning
    case .blocked: .attention
    }
  }

  var isLit: Bool { light == .blocked || isHighlighted }

  var edge: ColorResource { isLit ? .selection : .serverEdge }

  var partLine: ColorResource { light == .running ? .partLine : .serverEdge }
}
