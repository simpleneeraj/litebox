import SwiftUI

nonisolated struct ServerOutline: Shape {
  func path(in rect: CGRect) -> Path {
    let half = ServerMeasure.halfWidth
    let depth = ServerMeasure.depth
    let server = Isometric.polygon([
      Isometric.point(-half, -half), Isometric.point(half, -half), Isometric.point(half, -half, -depth),
      Isometric.point(half, half, -depth), Isometric.point(-half, half, -depth), Isometric.point(-half, half),
    ])
    return server.union(ServerLabelOutline().path(in: rect))
  }
}

#Preview {
  ServerOutline()
    .stroke()
    .frame(width: ServerMeasure.rowWidth, height: ServerMeasure.size.height)
    .padding()
}
