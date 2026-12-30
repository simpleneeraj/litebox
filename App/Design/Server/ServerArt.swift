import LiteboxCore
import SwiftUI

struct ServerArt: View {
  let kind: ServiceKind?
  let light: ServerLight
  let isHighlighted: Bool

  var body: some View {
    Canvas { context, _ in
      var context = context
      context.translateBy(x: ServerMeasure.shadowMargin, y: ServerMeasure.shadowMargin)
      ServerPainter(context: context, kind: kind, light: light, isHighlighted: isHighlighted).paint()
    }
    .padding(-ServerMeasure.shadowMargin)
    .frame(width: ServerMeasure.size.width, height: ServerMeasure.size.height)
    .accessibilityHidden(true)
  }
}

#Preview {
  HStack {
    ServerArt(kind: .website, light: .running, isHighlighted: false)
    ServerArt(kind: .api, light: .running, isHighlighted: true)
    ServerArt(kind: .cache, light: .off, isHighlighted: false)
    ServerArt(kind: .database, light: .blocked, isHighlighted: false)
  }
  .padding()
}
