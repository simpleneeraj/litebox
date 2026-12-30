import LiteboxCore
import SwiftUI

@main
struct LiteboxApp: App {
  static let mainWindow = "main"

  @State private var store: ProjectStore
  @State private var selectedProject: Project.ID?

  init() {
    let store = ProjectStore(engine: ContainerEngine())
    store.loadRecentFolders()
    _store = State(initialValue: store)
    _selectedProject = State(initialValue: store.projects.first?.id)
  }

  var body: some Scene {
    Window(Text(verbatim: Product.name), id: Self.mainWindow) {
      RootView(selectedProject: $selectedProject)
        .environment(store)
        .task {
          store.restoreStates()
          await store.loadRunningFolders()
          selectedProject = selectedProject ?? store.projects.first?.id
        }
        .frame(minWidth: Measure.windowMinimum.width, minHeight: Measure.windowMinimum.height)
    }
    .defaultSize(Measure.windowUsual)
    .commands {
      ProjectCommands(store: store, selectedProject: $selectedProject)
    }
    MenuBarExtra {
      MenuBarView()
        .environment(store)
    } label: {
      Label(
        Product.name, systemImage: store.hasRunningProject ? "square.stack.3d.up.fill" : "square.stack.3d.up")
    }
    .menuBarExtraStyle(.window)
  }
}
