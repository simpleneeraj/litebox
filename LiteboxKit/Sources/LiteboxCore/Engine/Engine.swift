public protocol Engine: Sendable {
  func status() async -> EngineStatus
  func startService(isFirstStart: Bool) async throws
  func lock(_ project: Project) throws -> ProjectLock
  func keepRunning(_ project: Project) throws -> ProjectLock
  func isKeptRunning(_ project: Project) -> Bool
  func changes() -> AsyncStream<ProjectChanges>
  func folders() async throws -> [String]
  func containers(of project: Project) async throws -> [ServiceContainer]
  func restored(_ project: Project) async throws -> Project
  func measured(_ project: Project) async throws -> Project
  func withSavedPorts(_ project: Project) async throws -> Project
  func forgetStop(of services: [Service], in project: Project) async throws
  @discardableResult
  func start(_ service: Service, in project: Project) async throws -> Platform
  func restart(_ service: Service, in project: Project) async throws -> Platform
  func stop(_ project: Project) async throws
  func stop(_ services: [Service], in project: Project) async throws
  func condition(of service: Service, in project: Project) async throws -> ServiceCondition
  func readiness(of service: Service, in project: Project) async throws -> Readiness
  func megabytes(of service: Service, in project: Project) async throws -> Int?
  func lastLines(_ count: Int, of service: Service, in project: Project) async throws -> [String]
  func logs(of service: Service, in project: Project) -> AsyncStream<String>
  func shell(in service: Service, of project: Project, hasTerminal: Bool) async throws -> ShellCommand
  func volumes(of project: Project) async throws -> [ProjectVolume]
  func remove(_ volumes: [ProjectVolume], of project: Project) async throws
  func hasRunningContainers() async throws -> Bool
  func checkServiceNames() async throws
}

extension Engine {
  public func runningServices(of project: Project) async throws -> [String] {
    try await containers(of: project).filter(\.isRunning).map(\.service)
  }
}
