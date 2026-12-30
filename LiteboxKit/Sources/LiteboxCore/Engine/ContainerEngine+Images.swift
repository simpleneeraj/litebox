import Foundation

extension ContainerEngine {
  func prepareImage(for arguments: RunArguments, in project: Project) async throws -> Platform {
    let chosen = arguments.service.settings.platform
    let saved = try await savedPlatforms(of: arguments.service)
    let wanted = chosen ?? .appleSilicon
    if saved.contains(wanted) { return wanted }
    let canUseSavedIntel = chosen == nil && saved.contains(.intel)
    if let lowDiskSpace = lowDiskSpace(for: project) {
      guard canUseSavedIntel else { throw lowDiskSpace }
      return .intel
    }
    do {
      try await fetchImage(for: arguments, platform: wanted)
      return wanted
    } catch EngineError.commandFailed(let command, let reason) {
      if canUseSavedIntel { return .intel }
      guard chosen == nil, ImageError.saysPlatformIsMissing(reason) else {
        throw EngineError.commandFailed(command: command, reason: reason)
      }
      try await fetchImage(for: arguments, platform: .intel)
      return .intel
    }
  }

  private func fetchImage(for arguments: RunArguments, platform: Platform) async throws {
    switch arguments.service.source {
    case .build(let settings):
      _ = try await command.run(arguments.build(settings, platform: platform))
    case .image(let name):
      _ = try await command.run(
        ["image", "pull", "--platform", platform.rawValue, "--progress", "none", name])
    }
  }

  private func savedPlatforms(of service: Service) async throws -> Set<Platform> {
    guard case .image(let name) = service.source else { return [] }
    do {
      let images = try decode([LocalImage].self, from: try await command.run(["image", "inspect", name]))
      return images.first?.platforms ?? []
    } catch EngineError.commandFailed {
      return []
    }
  }

  private func lowDiskSpace(for project: Project) -> LowDiskSpace? {
    guard !project.downloadsOnFullDisk, let freeBytes = freeBytes(),
      DiskSpace.isNearlyFull(freeBytes: freeBytes)
    else { return nil }
    return LowDiskSpace(freeBytes: freeBytes)
  }
}
