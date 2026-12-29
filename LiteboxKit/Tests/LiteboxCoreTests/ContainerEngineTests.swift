import Foundation
import Testing

@testable import LiteboxCore

@Suite(.enabled(if: ProcessInfo.processInfo.environment["LITEBOX_REAL_ENGINE"] != nil))
struct ContainerEngineTests {
  private let support = URL.temporaryDirectory.appending(path: UUID().uuidString)

  private var engine: ContainerEngine { ContainerEngine(support: support) }

  private func project(_ name: String, services: [Service]) -> Project {
    Project(name: "spike-\(name)", folder: support.path, servicesInStartOrder: services)
  }

  private func service(_ name: String, port: Int, source: String = "nginx:alpine") -> Service {
    Service(name: name, kind: .website, source: source, port: port)
  }

  private func withProject(
    _ project: Project, _ body: (Project) async throws -> Void
  ) async throws {
    do {
      try await body(project)
    } catch {
      try? await engine.delete(project)
      throw error
    }
    try await engine.delete(project)
    #expect(try await engine.containers(of: project).isEmpty)
  }

  private func fetch(_ host: String, from service: Service, in project: Project) async throws -> String {
    let id = ProjectNames(project).container(for: service.id)
    return try await ContainerCommand().run(["exec", id, "wget", "-qO-", "-T", "3", "http://\(host)"])
  }

  @Test func servicesFindEachOtherByNameAfterARestart() async throws {
    var api = service("api", port: 39_201)
    var web = service("web", port: 39_202)
    api.macPort = nil
    web.macPort = nil
    try await withProject(project("names", services: [api, web])) { project in
      #expect(try await engine.start(api, in: project) > 0)
      _ = try await engine.start(web, in: project)
      #expect(try await fetch("api", from: web, in: project).contains("nginx"))
      #expect(try await fetch("web", from: api, in: project).contains("nginx"))
      try await engine.stop(project)
      #expect(try await engine.containers(of: project).allSatisfy { !$0.isRunning })
      _ = try await engine.start(web, in: project)
      _ = try await engine.start(api, in: project)
      #expect(try await fetch("api", from: web, in: project).contains("nginx"))
    }
  }

  @Test func aNewSettingReplacesTheContainerAndTheSameOneKeepsIt() async throws {
    var api = service("api", port: 39_203)
    api.macPort = nil
    try await withProject(project("reuse", services: [api])) { project in
      _ = try await engine.start(api, in: project)
      let first = try await engine.containers(of: project)
      _ = try await engine.start(api, in: project)
      #expect(try await engine.containers(of: project) == first)
      let changed = Service(
        name: "api", kind: .website, source: "nginx:alpine", port: 39_204, environment: ["A": "1"])
      _ = try await engine.start(changed, in: project)
      let second = try await engine.containers(of: project)
      #expect(second.count == 1)
      #expect(second.first?.configHash != first.first?.configHash)
    }
  }

  @Test func followsLogs() async throws {
    var api = service("api", port: 39_205)
    api.macPort = nil
    try await withProject(project("logs", services: [api])) { project in
      _ = try await engine.start(api, in: project)
      let line = await engine.logs(of: api, in: project).first { _ in true }
      #expect(line != nil)
    }
  }

  @Test func reportsAServiceThatStopsAtOnce() async throws {
    let db = service("db", port: 39_206, source: "postgres:17-alpine")
    try await withProject(project("crash", services: [db])) { project in
      let error = await #expect(throws: EngineError.self) {
        for _ in 1...5 {
          _ = try await engine.start(db, in: project)
          try await Task.sleep(for: .seconds(1))
        }
      }
      guard case .stoppedAtOnce("db", let lines) = error else {
        Issue.record("Unexpected error: \(String(describing: error))")
        return
      }
      #expect(lines.joined().contains("POSTGRES_PASSWORD"))
    }
  }
}
