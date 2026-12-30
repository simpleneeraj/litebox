import LiteboxCore

nonisolated struct SampleEngine: Engine {
  func lock(_ project: Project) throws -> ProjectLock { .none }

  func restored(_ project: Project) async throws -> Project { project }

  func withSavedPorts(_ project: Project) async throws -> Project { project }

  func start(_ service: Service, in project: Project) async throws {
    try await Task.sleep(for: .milliseconds(700))
    if project.name == "notes-ai", service.macPort == PortConflict.sample.port {
      throw PortConflict.sample
    }
  }

  func stop(_ services: [Service], in project: Project) async throws {}

  func condition(of service: Service, in project: Project) async throws -> ServiceCondition { .running }

  func readiness(of service: Service, in project: Project) async throws -> Readiness { .ready }

  func megabytes(of service: Service, in project: Project) async throws -> Int {
    switch service.kind {
    case .website: 212
    case .api: 148
    case .cache: 24
    case .database: 96
    }
  }

  func lastLines(of service: Service, in project: Project) async throws -> [String] {
    sampleLogs(for: service.kind)
  }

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
