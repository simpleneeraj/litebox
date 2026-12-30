import LiteboxCore
import SwiftUI

struct ProjectMenu: View {
  @Binding var selectedProject: Project.ID?
  let onOpenFolder: () -> Void

  @Environment(ProjectStore.self) private var store

  var body: some View {
    Menu {
      Picker("Project", selection: $selectedProject) {
        ForEach(store.projects) { project in
          Label {
            Text(verbatim: project.name)
            Text(project.summary)
          } icon: {
            Image(systemName: "square.stack.3d.up")
          }
          .tag(Optional(project.id))
        }
      }
      .pickerStyle(.inline)
      .labelsHidden()
      ForEach(store.unreadableFolders, id: \.self) { folder in
        Button("\(URL(filePath: folder).lastPathComponent) can’t be read") {
          store.open(folder).map { selectedProject = $0 }
        }
      }
      Divider()
      Button("Open a Folder…", systemImage: "folder", action: onOpenFolder)
        .keyboardShortcut("o")
    } label: {
      Label {
        Text(verbatim: store.project(selectedProject)?.name ?? Product.name)
          .fontWeight(.semibold)
      } icon: {
        Image(systemName: "square.stack.3d.up")
      }
      .labelStyle(.titleAndIcon)
    }
  }
}

#Preview {
  ProjectMenu(selectedProject: .constant(Project.samples.first?.id)) {}
    .environment(ProjectStore.sample)
    .padding()
}
