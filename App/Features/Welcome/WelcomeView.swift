import LiteboxCore
import SwiftUI

struct WelcomeView: View {
  let onOpenFolder: () -> Void

  var body: some View {
    ContentUnavailableView {
      Label("Open a project folder", systemImage: "square.stack.3d.up")
    } description: {
      Text("\(Product.name) reads its compose.yaml and starts everything in the right order.")
    } actions: {
      MainButton(title: "Choose a Folder", systemImage: "folder", action: onOpenFolder)
    }
  }
}

#Preview {
  WelcomeView {}
}
