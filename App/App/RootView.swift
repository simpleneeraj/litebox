import LiteboxCore
import SwiftUI

struct RootView: View {
  @Binding var selectedProject: Project.ID?

  @Environment(ProjectStore.self) private var store
  @State private var selectedService: Service.ID?
  @State private var isChoosingFolder = false

  var body: some View {
    content
      .containerBackground(Color(.windowBackground), for: .window)
      .toolbar { toolbar }
      .toolbar(removing: .title)
      .toolbarBackgroundVisibility(.hidden, for: .windowToolbar)
      .task { store.prepareEngine() }
      .onChange(of: store.projects.first?.id) { _, first in
        selectedProject = selectedProject ?? first
      }
      .onChange(of: selectedProject) { selectedService = nil }
      .modifier(FolderPrompts(isChoosingFolder: $isChoosingFolder, selectedProject: $selectedProject))
  }

  @ViewBuilder
  private var content: some View {
    if store.enginePhase.blocksProjects {
      EngineView(phase: store.enginePhase)
    } else if let project = store.project(selectedProject) {
      ProjectView(project: project, selectedService: $selectedService)
        .inspector(isPresented: isShowingDetails) {
          details(of: project)
            .background(Color(.panelBackground), ignoresSafeAreaEdges: .all)
            .inspectorColumnWidth(Measure.details)
        }
    } else {
      WelcomeView(onOpenFolder: openFolder)
    }
  }

  @ViewBuilder
  private func details(of project: Project) -> some View {
    if let conflict = project.conflict, let service = project.blockedService {
      PortConflictView(conflict: conflict, serviceName: service.name) { fix in
        store.apply(fix, in: project.id)
      }
    } else if let service = selectedService.flatMap(project.service) {
      ServiceDetailView(service: service, project: project)
    }
  }

  @ToolbarContentBuilder
  private var toolbar: some ToolbarContent {
    ToolbarItem(placement: .navigation) {
      if !store.enginePhase.blocksProjects {
        ProjectMenu(selectedProject: $selectedProject, onOpenFolder: openFolder)
      }
    }
    ToolbarItem(placement: .primaryAction) {
      if !store.enginePhase.blocksProjects, let project = store.project(selectedProject) {
        Text(project.summary)
          .foregroundStyle(Color(.textSecondary))
          .monospacedDigit()
          .padding(.horizontal, Spacing.small)
      }
    }
    .sharedBackgroundVisibility(.hidden)
  }

  private var isShowingDetails: Binding<Bool> {
    Binding {
      let hasConflict = store.project(selectedProject)?.conflict != nil
      return hasConflict || selectedService != nil
    } set: { isShowing in
      if !isShowing { selectedService = nil }
    }
  }

  private func openFolder() {
    isChoosingFolder = true
  }
}

#Preview {
  RootView(selectedProject: .constant(Project.samples.first?.id))
    .environment(ProjectStore.sample)
}
