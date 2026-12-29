import CoreGraphics

nonisolated enum ServerMeasure {
  static let size = CGSize(width: 320, height: 232)
  static let shadowMargin: CGFloat = 28
  static let halfWidth: CGFloat = 100
  static let innerHalfWidth: CGFloat = 80
  static let depth: CGFloat = 40
  static let innerDepth: CGFloat = 12
  static let topCentre = CGPoint(x: 160, y: 92)
  static let openStep: CGFloat = 112
  static let closedStep: CGFloat = 52
  static let postInset: CGFloat = 14
  static let postWidth: CGFloat = 6
  static let leader: CGFloat = 40
  static let label = CGSize(width: 184, height: 50)
  static let labelCentre: CGFloat = 112
  static let rowWidth = size.width + leader + label.width
}
