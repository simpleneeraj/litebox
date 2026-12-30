import Foundation
import Testing

@testable import LiteboxCore

private let keepsNetworksApart = ProcessInfo.processInfo.isOperatingSystemAtLeast(
  OperatingSystemVersion(majorVersion: 27, minorVersion: 3, patchVersion: 0))

@Suite(.serialized, .enabled(if: ProcessInfo.processInfo.environment["LITEBOX_REAL_ENGINE"] != nil))
struct ContainerEngineTests {
  private let support = URL.temporaryDirectory.appending(path: UUID().uuidString)

  private let hostsFileDelay = Duration.seconds(1.5)

  var engine: ContainerEngine { ContainerEngine(support: support) }

  func project(_ name: String, services: [Service]) -> Project {
    Project(name: "spike-\(name)", folder: support.path, servicesInStartOrder: services)
  }

  private func service(_ name: String, macPort: Int? = nil, source: String = "nginx:alpine") -> Service {
    var service = Service(name: name, kind: .website, source: .image(source), port: 80)
    service.composePort = macPort
    return service
  }

  func withProject(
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

  private func expectReady(_ service: Service, in project: Project) async throws {
    for _ in 1...20 {
      if try await engine.readiness(of: service, in: project) == .ready { return }
      try await Task.sleep(for: .milliseconds(250))
    }
    Issue.record("\(service.name) never got ready")
  }

  private func queued(_ project: Project) -> Project {
    var project = project
    project.queueServices()
    return project
  }

  private func deleteVolumes(of project: Project) async throws {
    for volume in try await volumes() where volume.hasPrefix(ProjectNames(project).network) {
      _ = try await ContainerCommand().run(["volume", "delete", volume])
    }
  }

  private func volumes() async throws -> [String] {
    try await ContainerCommand().run(["volume", "list", "--quiet"]).split(separator: "\n").map(String.init)
  }

  private func fetch(_ host: String, from service: Service, in project: Project) async throws -> String {
    let id = ProjectNames(project).container(for: service.id)
    let request = ["exec", id, "wget", "-qO-", "-T", "3", "http://\(host)"]
    do {
      return try await ContainerCommand().run(request)
    } catch EngineError.commandFailed {
      try await Task.sleep(for: hostsFileDelay)
      return try await ContainerCommand().run(request)
    }
  }

  @Test func servicesFindEachOtherByNameAfterARestart() async throws {
    let api = service("api")
    let web = service("web")
    try await withProject(project("names", services: [api, web])) { project in
      try await engine.start(api, in: project)
      try await expectReady(api, in: project)
      #expect(try #require(await engine.megabytes(of: api, in: project)) > 0)
      try await engine.start(web, in: project)
      try await expectReady(web, in: project)
      #expect(try await fetch("api", from: web, in: project).contains("nginx"))
      #expect(try await fetch("web", from: api, in: project).contains("nginx"))
      try await engine.stop([api], in: project)
      #expect(try await engine.condition(of: api, in: project) != .running)
      #expect(try await engine.condition(of: web, in: project) == .running)
      try await engine.start(api, in: project)
      try await expectReady(api, in: project)
      #expect(try await fetch("api", from: web, in: project).contains("nginx"))
    }
  }

  @Test(.enabled(if: keepsNetworksApart, "macOS before 27.3 can cut off a network that comes back"))
  func aWholeProjectStartsAgain() async throws {
    let api = service("api")
    let web = service("web")
    try await withProject(project("again", services: [api, web])) { project in
      for service in project.services { try await engine.start(service, in: project) }
      try await engine.stop(project.services, in: project)
      #expect(try await engine.containers(of: project).allSatisfy { !$0.isRunning })
      for service in project.services.reversed() { try await engine.start(service, in: project) }
      try await expectReady(api, in: project)
      #expect(try await fetch("api", from: web, in: project).contains("nginx"))
    }
  }

  @Test func aNewSettingReplacesTheContainerAndTheSameOneKeepsIt() async throws {
    let api = service("api")
    try await withProject(project("reuse", services: [api])) { project in
      try await engine.start(api, in: project)
      let first = try await engine.containers(of: project)
      try await engine.start(api, in: project)
      #expect(try await engine.containers(of: project) == first)
      let changed = service("api", macPort: 39_204)
      try await engine.start(changed, in: project)
      let second = try await engine.containers(of: project)
      #expect(second.count == 1)
      #expect(second.first?.configHash != first.first?.configHash)
    }
  }

  @Test(arguments: [0, 50, 150, 300, 500])
  func aStartAfterACancelledOneHasAFullVolume(delay: Int) async throws {
    var settings = ServiceSettings()
    settings.volumes = [VolumeMount(source: .volume("data"), path: "/usr/share/nginx/html")]
    let web = Service(
      name: "web", kind: .website, source: .image("nginx:alpine"), port: nil, settings: settings)
    try await withProject(project("cancel", services: [web])) { project in
      let volume = ProjectNames(project).volume("data")
      let starting = Task { try await engine.start(web, in: project) }
      while try await !volumes().contains(volume) {}
      try await Task.sleep(for: .milliseconds(delay))
      starting.cancel()
      _ = await starting.result
      try await engine.start(web, in: project)
      let files = try await ContainerCommand().run(
        ["exec", ProjectNames(project).container(for: web.id), "ls", "/usr/share/nginx/html"])
      #expect(files.contains("index.html"))
      #expect(!files.contains("lost+found"))
      try await engine.delete(project)
      try await deleteVolumes(of: project)
    }
  }

  @Test func aStopFinishesEvenWhenItIsCancelled() async throws {
    let api = service("api")
    try await withProject(project("stop", services: [api])) { project in
      try await engine.start(api, in: project)
      let stopping = Task { try await engine.stop([api], in: project) }
      try await Task.sleep(for: .milliseconds(120))
      stopping.cancel()
      _ = await stopping.result
      #expect(try await engine.condition(of: api, in: project) != .running)
    }
  }

  @Test func rebuildsTheStateFromLabels() async throws {
    var slow = Service(name: "slow", kind: .api, source: .image("nginx:alpine"), port: 81)
    slow.composePort = nil
    var job = ServiceSettings()
    job.command = ["true"]
    let services = [
      service("db"),
      Service(name: "job", kind: .api, source: .image("nginx:alpine"), port: nil, settings: job),
      service("web"),
      slow,
    ]
    try await withProject(project("saved", services: services)) { project in
      #expect(try await engine.restored(project).phase == .off)
      try await engine.start(services[0], in: project)
      try await expectReady(services[0], in: project)
      try await engine.start(services[1], in: project)
      while try await engine.condition(of: services[1], in: project) == .running {}
      try await engine.start(services[3], in: project)
      let saved = try await engine.restored(project)
      #expect(saved.service("db")?.state.isRunning == true)
      #expect(saved.service("job")?.state == .finished)
      #expect(saved.service("web")?.state == .off)
      #expect(saved.service("slow")?.state == .waiting)
      let edited = Project(
        name: project.name, folder: project.folder, servicesInStartOrder: [service("db", macPort: 39_207)])
      let failure = try await engine.restored(edited).service("db")?.state.failure
      #expect(failure?.title == "db runs with older settings")
      #expect(try await engine.folders().contains(project.folder))
      let lock = try engine.lock(project)
      await #expect(throws: EngineError.projectBusy(project.name)) {
        try await engine.stop(services, in: project)
      }
      lock.release()
    }
  }

  @Test func aTakenPortNamesTheServiceAndTheChosenOneIsRemembered() async throws {
    let web = service("web", macPort: 39_211)
    let api = service("api", macPort: 39_211)
    try await withProject(project("ports", services: [web, api])) { project in
      try await engine.start(web, in: project)
      try await engine.start(web, in: project)
      let conflict = try #require(
        await #expect(throws: PortConflict.self) { try await engine.start(api, in: project) })
      #expect(conflict.port == 39_211)
      #expect(conflict.owner?.program == "web in \(support.lastPathComponent)")
      var fixed = project
      fixed.setState(.blocked(conflict), of: "api")
      fixed.apply(.useFreePort)
      try await engine.start(#require(fixed.service("api")), in: fixed)
      let reopened = try await engine.restored(project)
      #expect(reopened.service("api")?.macPort == conflict.freePort)
      #expect(reopened.service("api")?.state.failure == nil)
      #expect(try await fetch("api", from: web, in: project).contains("nginx"))
      try await engine.stop(project.services, in: project)
      #expect(try await engine.restored(project).service("api")?.macPort == conflict.freePort)
    }
  }

  @Test func followsLogs() async throws {
    let api = service("api")
    try await withProject(project("logs", services: [api])) { project in
      try await engine.start(api, in: project)
      let line = await engine.logs(of: api, in: project).first { _ in true }
      #expect(line != nil)
    }
  }

  @Test func readsTheExitCodeAndLastLinesOfAStoppedService() async throws {
    let db = service("db", source: "postgres:17-alpine")
    try await withProject(project("crash", services: [db])) { project in
      try await engine.start(db, in: project)
      var condition = try await engine.condition(of: db, in: project)
      for _ in 1...20 where condition == .running {
        try await Task.sleep(for: .milliseconds(250))
        condition = try await engine.condition(of: db, in: project)
      }
      #expect(condition == .stopped(exitCode: 1))
      #expect(try await engine.lastLines(20, of: db, in: project).joined().contains("POSTGRES_PASSWORD"))
    }
  }

  @Test func healthChecksPassFailAndTimeOut() async throws {
    var checks: [Service] = []
    for (name, command) in [("pass", ["true"]), ("fail", ["false"]), ("slow", ["sleep", "9"])] {
      var settings = ServiceSettings()
      settings.healthCheck = HealthCheck(command: command)
      settings.healthCheck?.timeout = .seconds(1)
      var service = Service(
        name: name, kind: .api, source: .image("nginx:alpine"), port: 80, settings: settings)
      service.composePort = nil
      checks.append(service)
    }
    try await withProject(project("health", services: checks)) { project in
      for service in checks { try await engine.start(service, in: project) }
      #expect(try await engine.readiness(of: checks[0], in: project) == .ready)
      #expect(try await engine.readiness(of: checks[1], in: project) == .notYet)
      let start = ContinuousClock.now
      #expect(try await engine.readiness(of: checks[2], in: project) == .notYet)
      #expect(ContinuousClock.now - start < .seconds(3))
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
      let states = StateLog()
      let runner = ProjectRunner(project: queued(project), engine: engine) { await states.add($0) }
      let running = Task {
        await runner.start()
        await runner.watch()
      }
      #expect(await states.waits(for: project.services.count))
      #expect(await states.readyOrder == ["db", "web"])
      running.cancel()
      await running.value
      #expect(
        try await fetch("localhost", from: project.services[1], in: project).contains("built-by-litebox"))
      try await query("create table kept(i int)", in: database)
    }
    try await withProject(project) { project in
      try await engine.start(project.services[0], in: project)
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
