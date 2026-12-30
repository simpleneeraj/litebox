extension ContainerEngine {
  public func volumes(of project: Project) async throws -> [ProjectVolume] {
    let records = try decode(
      [VolumeRecord].self, from: try await command.run(["volume", "list", "--format", "json"]))
    let names = ProjectNames(project)
    return records.compactMap { $0.volume(of: names) }.sorted { $0.name < $1.name }
  }

  public func remove(_ volumes: [ProjectVolume], of project: Project) async throws {
    let lock = try lock(project)
    defer { lock.release() }
    guard !volumes.isEmpty else { return }
    let ids = volumes.map(\.id)
    guard try await Set(ids).isSubset(of: self.volumes(of: project).map(\.id)) else {
      throw EngineError.volumesChanged(project: project.name)
    }
    let users = try await containers(usingAnyOf: ids)
    if let stranger = users.first(where: { $0.project != ProjectNames(project).network }) {
      throw EngineError.volumeInUse(container: stranger.displayName)
    }
    if !users.isEmpty { _ = try await command.run(["delete", "--force"] + users.map(\.id)) }
    _ = try await command.run(["volume", "delete"] + ids)
  }

  private func containers(usingAnyOf volumes: [String]) async throws -> [ServiceContainer] {
    let json = try await command.run(["list", "--all", "--format", "json"])
    return try decode([ServiceContainer].self, from: json).filter { !$0.volumes.isDisjoint(with: volumes) }
  }
}
