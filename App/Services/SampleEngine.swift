import LiteboxCore

nonisolated struct SampleEngine: Engine {
  func status() async -> EngineStatus { .running }

  func startService(isFirstStart: Bool) async throws {}

  func lock(_ project: Project) throws -> ProjectLock { .none }

  func keepRunning(_ project: Project) throws -> ProjectLock { .none }

  func isKeptRunning(_ project: Project) -> Bool { false }

  func changes() -> AsyncStream<ProjectChanges> { AsyncStream { $0.finish() } }

  func folders() async throws -> [String] { [] }

  func containers(of project: Project) async throws -> [ServiceContainer] { [] }

  func restored(_ project: Project) async throws -> Project { project }

  func measured(_ project: Project) async throws -> Project { project }

  func withSavedPorts(_ project: Project) async throws -> Project { project }

  func forgetStop(of services: [Service], in project: Project) async throws {}

  func start(_ service: Service, in project: Project) async throws -> Platform { .appleSilicon }

  func restart(_ service: Service, in project: Project) async throws -> Platform { .appleSilicon }

  func stop(_ project: Project) async throws {}

  func stop(_ services: [Service], in project: Project) async throws {}

  func condition(of service: Service, in project: Project) async throws -> ServiceCondition { .running }

  func readiness(of service: Service, in project: Project) async throws -> Readiness { .ready }

  func megabytes(of service: Service, in project: Project) async throws -> Int? {
    switch service.kind {
    case .website: 212
    case .api: 148
    case .cache: 24
    case .database: 96
    }
  }

  func lastLines(
    _ count: Int, of service: Service, in project: Project
  ) async throws -> [String] {
    sampleLogs(for: service.kind)
  }

  func shell(in service: Service, of project: Project, hasTerminal: Bool) async throws -> ShellCommand {
    throw EngineError.notRunning(service: service.name)
  }

  func volumes(of project: Project) async throws -> [ProjectVolume] { [] }

  func remove(_ volumes: [ProjectVolume], of project: Project) async throws {}

  func hasRunningContainers() async throws -> Bool { false }

  func checkServiceNames() async throws {}

  func logs(of service: Service, in project: Project) -> AsyncStream<String> {
    let lines = sampleLogs(for: service.kind)
    return AsyncStream { continuation in
      let task = Task {
        for line in lines {
          continuation.yield(line)
          try? await Task.sleep(for: .milliseconds(250))
        }
        continuation.finish()
      }
      continuation.onTermination = { _ in task.cancel() }
    }
  }

  private func sampleLogs(for kind: ServiceKind) -> [String] {
    switch kind {
    case .website:
      [
        "next dev on port 3000", "ready in 1.1s", "GET / 200 in 84ms", "GET /menu 200 in 31ms",
        "POST /cart 200 in 46ms",
      ]
    case .api:
      [
        "connected to postgres at db:5432", "connected to redis at cache:6379", "listening on :8080",
        "GET /products 200 12ms",
      ]
    case .cache:
      ["Server initialized", "Ready to accept connections tcp"]
    case .database:
      [
        "database directory found in volume db-data", "listening on 0.0.0.0, port 5432",
        "database system is ready to accept connections",
      ]
    }
  }
}
