import SwiftUI

struct WelcomeView: View {
  let onOpenFolder: () -> Void

  var body: some View {
    ContentUnavailableView {
      Label("Open a project folder", systemImage: "square.stack.3d.up")
    } description: {
      Text("Litebox reads its compose.yaml and starts everything in the right order.")
    } actions: {
      MainButton(title: "Choose a Folder", symbol: "folder", action: onOpenFolder)
    }
  }
}

#Preview {
  WelcomeView {}
}
