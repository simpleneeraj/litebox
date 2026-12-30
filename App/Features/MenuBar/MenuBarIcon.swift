import LiteboxCore
import SwiftUI

struct MenuBarIcon: View {
  let isRunning: Bool

  var body: some View {
    Image(systemName: isRunning ? "square.stack.3d.up.fill" : "square.stack.3d.up")
      .accessibilityLabel(description)
  }

  private var description: Text {
    isRunning ? Text("\(Product.name), a project is on") : Text("\(Product.name), everything is off")
  }
}

#Preview {
  HStack {
    MenuBarIcon(isRunning: true)
    MenuBarIcon(isRunning: false)
  }
  .padding()
}
