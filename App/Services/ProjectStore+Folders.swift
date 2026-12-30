import LiteboxCore

extension ProjectStore {
  var needsAnswer: Bool {
    unsupportedProject != nil || openFailure != nil
  }

  func loadRecentFolders() {
    recents.paths.forEach(load)
  }

  func loadRunningFolders() async {
    for folder in (try? await engine.folders()) ?? [] where !isListed(folder) {
      load(folder)
    }
    restoreStates()
  }

  func open(_ folder: String) -> Project.ID? {
    guard let compose = read(folder) else { return nil }
    guard !needsConsent(compose) else {
      unsupportedProject = compose
      return nil
    }
    return accept(compose)
  }

  func accept(_ compose: ComposeProject) -> Project.ID {
    let project = compose.project
    acceptedKeys[project.id] = compose.unsupportedNames
    guard !tasks.isChanging(project.id) else { return project.id }
    unreadableFolders.removeAll { $0 == project.folder }
    projects.removeAll { $0.id == project.id }
    projects.insert(project, at: 0)
    recents.add(project.folder)
    followAgain(project.id)
    return project.id
  }

  func forget(_ folder: String) {
    unreadableFolders.removeAll { $0 == folder }
    recents.remove(folder)
  }

  private func isListed(_ folder: String) -> Bool {
    unreadableFolders.contains(folder) || projects.contains { $0.folder == folder }
  }

  private func load(_ folder: String) {
    do {
      let compose = try ComposeProject.read(folder)
      acceptedKeys[compose.project.id] = compose.unsupportedNames
      projects.append(compose.project)
    } catch {
      unreadableFolders.append(folder)
    }
  }

  private func read(_ folder: String) -> ComposeProject? {
    do {
      return try ComposeProject.read(folder)
    } catch {
      openFailure = OpenFailure(folder: folder, error: error)
      return nil
    }
  }

  private func needsConsent(_ compose: ComposeProject) -> Bool {
    compose.needsConsent(beyond: acceptedKeys[compose.project.id] ?? [])
  }

  func rereadFile(of id: Project.ID) -> Bool {
    guard let project = project(id), let compose = read(project.folder) else { return false }
    guard !needsConsent(compose) else {
      unsupportedProject = compose
      return false
    }
    update(id) { $0 = compose.project }
    return true
  }
}
