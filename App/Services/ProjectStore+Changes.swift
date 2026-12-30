import AppKit
import LiteboxCore
import Network

extension ProjectStore {
  func watchForChanges() {
    Task {
      for await changes in engine.changes() { await react(to: changes) }
    }
    Task {
      let returns = NotificationCenter.default.notifications(named: NSApplication.didBecomeActiveNotification)
      for await _ in returns.map({ _ in }) { checkEngineOnReturn() }
    }
    Task {
      let wakes = NSWorkspace.shared.notificationCenter.notifications(named: NSWorkspace.didWakeNotification)
      for await _ in wakes.map({ _ in }) { await readEverythingAgain() }
    }
    Task {
      for await _ in NWPathMonitor() { await readEverythingAgain() }
    }
  }

  private func react(to changes: ProjectChanges) async {
    await noticeStartedEngine()
    for project in projects where changes.concern(project) { refresh(project) }
    if changes.concernOthers(than: projects) { await loadRunningFolders() }
  }

  private func readEverythingAgain() async {
    await noticeStartedEngine()
    projects.forEach(refresh)
  }

  private func noticeStartedEngine() async {
    guard enginePhase.blocksProjects, !enginePhase.isStarting else { return }
    await EngineSetup(engine: engine).check { await self.setEnginePhase($0) }
  }

  private func refresh(_ project: Project) {
    guard !tasks.isChanging(project.id) else { return }
    if let edited = editedProject(project) {
      update(project.id) { $0 = edited }
      followAgain(project.id)
    } else {
      tasks.lookAgain(at: project.id)
    }
  }

  private func editedProject(_ project: Project) -> Project? {
    guard let compose = try? ComposeProject.read(project.folder) else { return nil }
    return project.edited(by: compose, accepting: acceptedKeys[project.id] ?? [])
  }
}
