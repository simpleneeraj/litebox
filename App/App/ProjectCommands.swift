import LiteboxCore
import SwiftUI

struct ProjectCommands: Commands {
  let store: ProjectStore
  @Binding var selectedProject: Project.ID?

  var body: some Commands {
    CommandMenu("Project") {
      Button("Start", systemImage: "play") { project.map { store.start($0.id) } }
        .keyboardShortcut("r")
        .disabled(!canStart)
      Button("Stop", systemImage: "stop") { project.map { store.stop($0.id) } }
        .keyboardShortcut(".")
        .disabled(project == nil || project?.phase == .off)
      Divider()
      Picker("Switch Project", selection: $selectedProject) {
        ForEach(store.projects) { project in
          Text(verbatim: project.name).tag(Optional(project.id))
        }
      }
    }
  }

  private var canStart: Bool {
    switch project?.phase {
    case .off, .partlyRunning: true
    default: false
    }
  }

  private var project: Project? { store.project(selectedProject) }
}
