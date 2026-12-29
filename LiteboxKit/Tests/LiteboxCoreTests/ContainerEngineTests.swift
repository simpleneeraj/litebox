import Foundation
import Testing

@testable import LiteboxCore

@Suite(.serialized, .enabled(if: ProcessInfo.processInfo.environment["LITEBOX_REAL_ENGINE"] != nil))
struct ContainerEngineTests {
  private let support = URL.temporaryDirectory.appending(path: UUID().uuidString)

  private var engine: ContainerEngine { ContainerEngine(support: support) }

  private func project(_ name: String, services: [Service]) -> Project {
    Project(name: "spike-\(name)", folder: support.path, servicesInStartOrder: services)
  }

  private func service(_ name: String, port: Int, source: String = "nginx:alpine") -> Service {
    Service(name: name, kind: .website, source: .image(source), port: port)
  }

  private func withProject(
    _ project: Project, _ body: (Project) async throws -> Void
  ) async throws {
    do {
      try await body(project)
    } catch {
      try? await engine.delete(project)
      try? await deleteVolumes(of: project)
      throw error
    }
    try await engine.delete(project)
    #expect(try await engine.containers(of: project).isEmpty)
  }

  private func deleteVolumes(of project: Project) async throws {
    let volumes = try await ContainerCommand().run(["volume", "list", "--quiet"]).split(separator: "\n")
    for volume in volumes where volume.hasPrefix(ProjectNames(project).network) {
      _ = try await ContainerCommand().run(["volume", "delete", String(volume)])
    }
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
      let changed = service("api", port: 39_204)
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

  @Test func aComposeProjectBuildsAndKeepsItsDataWhenDeleted() async throws {
    let folder = support.appending(path: "shop")
    try FileManager.default.createDirectory(
      at: folder.appending(path: "web"), withIntermediateDirectories: true)
    try """
    services:
      web:
        build: ./web
        depends_on: [db]
      db:
        image: postgres:17-alpine
        environment: { POSTGRES_PASSWORD: x }
        volumes: [data:/var/lib/postgresql/data]
    volumes:
      data:
    """.write(to: folder.appending(path: "compose.yaml"), atomically: true, encoding: .utf8)
    try """
    FROM nginx:alpine
    RUN echo built-by-litebox > /usr/share/nginx/html/index.html
    """.write(to: folder.appending(path: "web/Dockerfile"), atomically: true, encoding: .utf8)
    let project = try ComposeProject(folder: folder, environment: [:]).project
    let names = ProjectNames(project)
    let database = names.container(for: "db")

    try await withProject(project) { project in
      for service in project.services { _ = try await engine.start(service, in: project) }
      #expect(
        try await fetch("localhost", from: project.services[1], in: project).contains("built-by-litebox"))
      try await query("create table kept(i int)", in: database)
    }
    try await withProject(project) { project in
      _ = try await engine.start(project.services[0], in: project)
      #expect(try await query("\\dt", in: database).contains("kept"))
    }
    try await deleteVolumes(of: project)
    _ = try await ContainerCommand().run(["image", "delete", names.container(for: "web")])
  }

  @discardableResult
  private func query(_ sql: String, in container: String) async throws -> String {
    for _ in 1...20 {
      let ready = try? await ContainerCommand().run(["exec", container, "pg_isready", "-h", "localhost"])
      if ready != nil { break }
      try await Task.sleep(for: .milliseconds(500))
    }
    return try await ContainerCommand().run(["exec", container, "psql", "-U", "postgres", "-tAc", sql])
  }
}
