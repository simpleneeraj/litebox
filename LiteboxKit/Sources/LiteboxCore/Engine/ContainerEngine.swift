import Foundation

public struct ContainerEngine: Engine {
  let command: ContainerCommand
  let support: URL
  let toolSupport: URL
  let freeBytes: @Sendable () -> Int64?
  let lsof = ContainerCommand(executable: URL(filePath: "/usr/sbin/lsof"))

  public init(
    command: ContainerCommand = ContainerCommand(),
    support: URL = .applicationSupportDirectory.appending(path: Product.name),
    toolSupport: URL = .applicationSupportDirectory.appending(path: "com.apple.container"),
    freeBytes: (@Sendable () -> Int64?)? = nil
  ) {
    self.command = command
    self.support = support
    self.toolSupport = toolSupport
    self.freeBytes = freeBytes ?? { DiskSpace.freeBytes(at: toolSupport) }
  }

  public func lock(_ project: Project) throws -> ProjectLock {
    try ProjectLock(project: project, support: support)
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

  public func hasRunningContainers() async throws -> Bool {
    try await !runningContainers().isEmpty
  }

  func runningContainers() async throws -> [ServiceContainer] {
    try decode([ServiceContainer].self, from: try await command.run(["list", "--format", "json"]))
  }

  public func megabytes(of service: Service, in project: Project) async throws -> Int? {
    let id = ProjectNames(project).container(for: service.id)
    let json = try await command.run(["stats", "--no-stream", "--format", "json", id])
    return try decode([ContainerStats].self, from: json).first?.megabytes
  }

  func names(of resource: String) async throws -> [String] {
    try await command.run([resource, "list", "--quiet"]).split(separator: "\n").map(String.init)
  }

  func decode<Value: Decodable>(_ type: Value.Type, from json: String) throws -> Value {
    try JSONDecoder().decode(type, from: Data(json.utf8))
  }
}
