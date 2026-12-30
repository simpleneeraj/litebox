import LiteboxCore
import SwiftUI

struct MenuBarView: View {
  @Environment(ProjectStore.self) private var store
  @Environment(\.openWindow) private var openWindow

  var body: some View {
    VStack(alignment: .leading, spacing: Spacing.small) {
      ForEach(store.projects) { project in
        MenuBarRow(project: project)
      }
      Divider()
      HStack {
        Button("Open \(Product.name)", systemImage: "macwindow", action: showWindow)
        Spacer()
        Button("Quit", systemImage: "power") { NSApplication.shared.terminate(nil) }
      }
      .buttonStyle(.borderless)
      .foregroundStyle(.primary)
      .padding(Spacing.small)
    }
    .padding(Spacing.small)
    .frame(width: Measure.menuBarPanel)
    .onChange(of: store.needsAnswer) { _, needsAnswer in
      if needsAnswer { showWindow() }
    }
  }

  private func showWindow() {
    openWindow(id: LiteboxApp.mainWindow)
    NSApplication.shared.activate()
  }
}

#Preview {
  MenuBarView()
    .environment(ProjectStore.sample)
}
