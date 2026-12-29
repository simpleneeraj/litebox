import Foundation

public struct ContainerEngine: Engine {
  private let command: ContainerCommand
  private let support: URL

  public init(
    command: ContainerCommand = ContainerCommand(),
    support: URL = .applicationSupportDirectory.appending(path: Product.name)
  ) {
    self.command = command
    self.support = support
  }

  public func start(_ service: Service, in project: Project) async throws -> Int {
    let names = ProjectNames(project)
    let hosts = HostsFile(project: project, names: names, support: support)
    let existing = try await containers(of: project)
    try await createNetwork(names.network)
    try hosts.write(existing)
    let arguments = RunArguments(service: service, project: project, hostsFile: hosts.url)
    try await run(arguments, replacing: existing.first { $0.service == service.name })
    try hosts.write(try await containers(of: project))
    return try await megabytes(of: service, id: names.container(for: service.id))
  }

  public func stop(_ project: Project) async throws {
    let running = try await containers(of: project).filter(\.isRunning).map(\.id)
    guard !running.isEmpty else { return }
    _ = try await command.run(["stop"] + running)
  }

  public func delete(_ project: Project) async throws {
    let names = ProjectNames(project)
    let ids = try await containers(of: project).map(\.id)
    if !ids.isEmpty {
      _ = try await command.run(["delete", "--force"] + ids)
    }
    if try await self.names(of: "network").contains(names.network) {
      _ = try await command.run(["network", "delete", names.network])
    }
    try HostsFile(project: project, names: names, support: support).remove()
  }

  public func containers(of project: Project) async throws -> [ServiceContainer] {
    let label = "\(ContainerLabel.project)=\(ProjectNames(project).network)"
    let json = try await command.run(["list", "--all", "--label", label, "--format", "json"])
    return try decode([ServiceContainer].self, from: json)
  }

  public func logs(of service: Service, in project: Project) -> AsyncStream<String> {
    command.lines(["logs", "--follow", "-n", "200", ProjectNames(project).container(for: service.id)])
  }

  private func run(_ arguments: RunArguments, replacing existing: ServiceContainer?) async throws {
    guard let existing, existing.configHash == arguments.configHash else {
      try await replace(existing, with: arguments)
      return
    }
    guard !existing.isRunning else { return }
    _ = try await command.run(["start", existing.id])
  }

  private func replace(_ existing: ServiceContainer?, with arguments: RunArguments) async throws {
    if let build = arguments.build {
      _ = try await command.run(build)
    }
    try await createVolumes(for: arguments)
    if let existing {
      _ = try await command.run(["delete", "--force", existing.id])
    }
    _ = try await command.run(arguments.all)
  }

  private func createVolumes(for arguments: RunArguments) async throws {
    let existing = try await names(of: "volume")
    for volume in arguments.newVolumes where !existing.contains(volume.name) {
      _ = try await command.run(volume.create)
      do {
        _ = try await command.run(volume.fill)
      } catch {
        _ = try await command.run(["volume", "delete", volume.name])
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

  private func createNetwork(_ name: String) async throws {
    guard try await !names(of: "network").contains(name) else { return }
    _ = try await command.run(["network", "create", "--label", "\(ContainerLabel.project)=\(name)", name])
  }

  private func names(of resource: String) async throws -> [String] {
    try await command.run([resource, "list", "--quiet"]).split(separator: "\n").map(String.init)
  }

  private func megabytes(of service: Service, id: String) async throws -> Int {
    let json = try await command.run(["stats", "--no-stream", "--format", "json", id])
    guard let megabytes = try decode([ContainerStats].self, from: json).first?.megabytes else {
      let log = try await command.run(["logs", "-n", "20", id])
      throw EngineError.stoppedAtOnce(
        service: service.name, lastLines: log.split(separator: "\n").map(String.init))
    }
    return megabytes
  }

  private func decode<Value: Decodable>(_ type: Value.Type, from json: String) throws -> Value {
    try JSONDecoder().decode(type, from: Data(json.utf8))
  }
}
