extension Project {
  mutating func restorePlatforms(of containers: [ServiceContainer]) {
    for container in containers {
      setPlatform(container.platform, of: container.service)
    }
  }

  func hasSameSettings(as other: Project) -> Bool {
    name == other.name && secretVariables == other.secretVariables
      && services.map(\.withoutState) == other.services.map(\.withoutState)
  }

  public func edited(by compose: ComposeProject, accepting names: Set<String>) -> Project? {
    let edited = compose.project
    guard !compose.needsConsent(beyond: names), !hasSameSettings(as: edited) else { return nil }
    return losesContainers(to: edited) ? nil : edited
  }

  private func losesContainers(to edited: Project) -> Bool {
    ProjectNames(self).network != ProjectNames(edited).network
      && services.contains(where: \.state.mayHaveRunningContainer)
  }
}
