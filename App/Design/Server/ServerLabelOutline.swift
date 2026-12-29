import SwiftUI

nonisolated struct ServerLabelOutline: Shape {
  func path(in rect: CGRect) -> Path {
    let label = CGRect(
      x: rect.maxX - ServerMeasure.label.width, y: ServerMeasure.labelCentre - ServerMeasure.label.height / 2,
      width: ServerMeasure.label.width, height: ServerMeasure.label.height)
    return Path(roundedRect: label, cornerRadius: Radius.row)
  }
}
