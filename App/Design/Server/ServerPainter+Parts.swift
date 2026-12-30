import SwiftUI

extension ServerPainter {
  func paintParts() {
    switch kind {
    case .website: paintBrowser()
    case .api: paintChips()
    case .cache: paintMemorySticks()
    case .database: paintDisks()
    case nil: break
    }
  }

  private func paintBrowser() {
    paintBlock(CGRect(x: -52, y: -40, width: 104, height: 80), height: 15)
    paintLine(from: CGPoint(x: -52, y: -24), to: CGPoint(x: 52, y: -24), height: 3)
    for x in [-45.0, -34, -23] {
      paintLine(from: CGPoint(x: x, y: -32), to: CGPoint(x: x + 6, y: -32), height: 3)
    }
    for (y, end) in [(-12.0, 10.0), (0, 30), (12, -4)] {
      paintLine(from: CGPoint(x: -42, y: y), to: CGPoint(x: end, y: y), height: 3)
    }
    fill(Isometric.flat(CGRect(x: -42, y: 22, width: 28, height: 10), height: 3), lamp)
  }

  private func paintChips() {
    let floor = -ServerMeasure.innerDepth
    for y in [-32.0, 32] {
      paintLine(from: CGPoint(x: -66, y: y), to: CGPoint(x: 66, y: y), height: floor, color: trace)
      paintLine(from: CGPoint(x: y, y: -66), to: CGPoint(x: y, y: 66), height: floor, color: trace)
    }
    for (x, y) in [(-50.0, -50.0), (14, -50), (-50, 14), (14, 14)] {
      paintBlock(CGRect(x: x, y: y, width: 36, height: 36), height: 12)
      fill(Isometric.flat(CGRect(x: x + 9, y: y + 9, width: 18, height: 18)), .partFront, line: partLine)
    }
  }

  private func paintMemorySticks() {
    for y in stride(from: -62.0, through: 54, by: 19) {
      paintBlock(CGRect(x: -60, y: y, width: 120, height: 8), height: 20)
      for x in [-42.0, -12, 18] {
        paintLine(from: CGPoint(x: x, y: y + 4), to: CGPoint(x: x + 18, y: y + 4), height: 8, width: 2)
      }
    }
  }

  private func paintDisks() {
    paintDisk(radius: 60, base: -12, thickness: 5)
    paintDisk(radius: 56, base: -3, thickness: 5)
    paintDisk(radius: 52, base: 6, thickness: 5)
    stroke(ellipse(radius: 30, height: 11), partLine, width: 1)
    paintDisk(radius: 13, base: 11, thickness: 5)
  }

  private var trace: ColorResource {
    if light == .blocked { return .serverSlot }
    return isHighlighted ? .windowBackground : partLine
  }

  private func paintLine(
    from start: CGPoint, to end: CGPoint, height: CGFloat, width: CGFloat = 1.2, color: ColorResource? = nil
  ) {
    stroke(Isometric.line(from: start, to: end, height: height), color ?? partLine, width: width)
  }

  private func paintBlock(_ area: CGRect, height: CGFloat) {
    let below = (ServerMeasure.innerDepth - height)...ServerMeasure.innerDepth
    fill(Isometric.front(area.minX...area.maxX, below: below, at: area.maxY), .partFront, line: partLine)
    fill(Isometric.side(area.minY...area.maxY, below: below, at: area.maxX), .partSide, line: partLine)
    fill(Isometric.flat(area, height: -below.lowerBound), .partTop, line: partLine, width: 1)
  }

  private func paintDisk(radius: CGFloat, base: CGFloat, thickness: CGFloat) {
    let lower = ellipse(radius: radius, height: base)
    let upper = ellipse(radius: radius, height: base + thickness)
    fill(lower, .partFront, line: partLine, width: 0.9)
    fill(upper, .partTop, line: partLine, width: 1)
  }

  private func ellipse(radius: CGFloat, height: CGFloat) -> Path {
    let centre = Isometric.point(0, 0, height)
    let size = CGSize(width: radius * 2.262, height: radius * 1.301)
    return Path(
      ellipseIn: CGRect(
        x: centre.x - size.width / 2, y: centre.y - size.height / 2, width: size.width, height: size.height))
  }
}
