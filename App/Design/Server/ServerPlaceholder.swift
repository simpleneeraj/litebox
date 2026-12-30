import SwiftUI

struct ServerPlaceholder: View {
  var body: some View {
    ZStack {
      ServerCaseOutline()
        .stroke(Color(.serverEdge), style: dashes)
      Isometric.flat(well)
        .stroke(Color(.serverEdge).secondary, style: dashes)
    }
    .frame(width: ServerMeasure.size.width, height: ServerMeasure.size.height)
    .accessibilityHidden(true)
  }

  private var dashes: StrokeStyle { StrokeStyle(lineWidth: 1.4, dash: [5, 5]) }

  private var well: CGRect {
    let half = ServerMeasure.innerHalfWidth
    return CGRect(x: -half, y: -half, width: 2 * half, height: 2 * half)
  }
}

private struct ServerCaseOutline: Shape {
  nonisolated func path(in rect: CGRect) -> Path {
    var path = Isometric.roundedSquare(half: ServerMeasure.halfWidth, corner: 12)
    path.addPath(ServerCase.outline)
    return path
  }
}

#Preview {
  ServerPlaceholder()
    .padding()
}
