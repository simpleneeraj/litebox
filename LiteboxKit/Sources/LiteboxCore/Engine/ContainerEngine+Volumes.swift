extension ContainerEngine {
  func createVolumes(for arguments: RunArguments) async throws {
    let existing = try await names(of: "volume")
    for volume in arguments.newVolumes where !existing.contains(volume.name) {
      _ = try await command.run(volume.create)
      do {
        _ = try await command.run(volume.fill)
      } catch {
        try await command.runToTheEnd(["volume", "delete", volume.name])
        try Task.checkCancellation()
        guard try await hasImage(volume.image) else { throw error }
        _ = try await command.run(volume.create)
      }
    }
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
