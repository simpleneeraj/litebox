extension ContainerEngine {
  func createVolumes(for arguments: RunArguments) async throws {
    let existing = try await names(of: "volume")
    for volume in arguments.newVolumes where !existing.contains(volume.name) {
      try await command.runToTheEnd(volume.create)
      do {
        try Task.checkCancellation()
        _ = try await command.run(volume.fill)
      } catch {
        try await Task { try await delete(volume) }.value
        try Task.checkCancellation()
        guard try await hasImage(volume.image) else { throw error }
        _ = try await command.run(volume.create)
      }
    }
  }

  private func delete(_ volume: NewVolume) async throws {
    for _ in 1...10 {
      _ = try? await command.run(["delete", "--force", volume.filler])
      if (try? await command.run(["volume", "delete", volume.name])) != nil { return }
      try await Task.sleep(for: .milliseconds(200))
    }
    _ = try await command.run(["volume", "delete", volume.name])
  }

  private func hasImage(_ name: String) async throws -> Bool {
    do {
      _ = try await command.run(["image", "inspect", name])
      return true
    } catch EngineError.commandFailed {
      return false
    }
  }
}
