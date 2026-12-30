import Foundation

public struct ContainerEngine: Engine {
  let command: ContainerCommand
  let support: URL
  let lsof = ContainerCommand(executable: URL(filePath: "/usr/sbin/lsof"))

  public init(
    command: ContainerCommand = ContainerCommand(),
    support: URL = .applicationSupportDirectory.appending(path: Product.name)
  ) {
    self.command = command
    self.support = support
  }

  public func lock(_ project: Project) throws -> ProjectLock {
    try ProjectLock(project: project, support: support)
  }

  public func start(_ service: Service, in project: Project) async throws {
    let names = ProjectNames(project)
    let hosts = HostsFile(project: project, names: names, support: support)
    let existing = try await containers(of: project)
    try await checkPorts(of: service, in: project)
    try await createNetwork(names.network)
    try hosts.write(existing)
    let arguments = RunArguments(service: service, project: project, hostsFile: hosts.url)
    try await run(arguments, replacing: existing.first { $0.service == service.name })
    try hosts.write(try await containers(of: project))
  }

  public func stop(_ services: [Service], in project: Project) async throws {
    let lock = try lock(project)
    defer { lock.release() }
    let names = Set(services.map(\.name))
    let running = try await containers(of: project).filter { $0.isRunning && names.contains($0.service) }
    guard !running.isEmpty else { return }
    try await command.runToTheEnd(["stop"] + running.map(\.id))
  }

  public func delete(_ project: Project) async throws {
    let lock = try lock(project)
    defer { lock.release() }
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

  public func folders() async throws -> [String] {
    let json = try await command.run(["list", "--label", ContainerLabel.folder, "--format", "json"])
    return Set(try decode([ServiceContainer].self, from: json).compactMap(\.folder)).sorted()
  }

  public func containers(of project: Project) async throws -> [ServiceContainer] {
    let label = "\(ContainerLabel.project)=\(ProjectNames(project).network)"
    let json = try await command.run(["list", "--all", "--label", label, "--format", "json"])
    return try decode([ServiceContainer].self, from: json)
  }

  func runningContainers() async throws -> [ServiceContainer] {
    try decode([ServiceContainer].self, from: try await command.run(["list", "--format", "json"]))
  }

  public func megabytes(of service: Service, in project: Project) async throws -> Int {
    let id = ProjectNames(project).container(for: service.id)
    let json = try await command.run(["stats", "--no-stream", "--format", "json", id])
    return try decode([ContainerStats].self, from: json).first?.megabytes ?? 0
  }

  public func lastLines(of service: Service, in project: Project) async throws -> [String] {
    let id = ProjectNames(project).container(for: service.id)
    return try await command.run(["logs", "-n", "20", id]).split(separator: "\n").map(String.init)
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

  private func createNetwork(_ name: String) async throws {
    guard try await !names(of: "network").contains(name) else { return }
    _ = try await command.run(["network", "create", "--label", "\(ContainerLabel.project)=\(name)", name])
  }

  func names(of resource: String) async throws -> [String] {
    try await command.run([resource, "list", "--quiet"]).split(separator: "\n").map(String.init)
  }

  private func decode<Value: Decodable>(_ type: Value.Type, from json: String) throws -> Value {
    try JSONDecoder().decode(type, from: Data(json.utf8))
  }
}
