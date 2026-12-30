import Testing

@testable import LiteboxCore
@testable import LiteboxTestSupport

@Suite(.timeLimit(.minutes(1)))
struct StartAfterStopTests {
  private func shop(port: Int) -> Project {
    var needsDatabase = ServiceSettings()
    needsDatabase.dependsOn = ["db"]
    return Project(
      name: "shop", folder: "/shop",
      servicesInStartOrder: [
        Service(name: "db", kind: .database, source: .image("x"), port: port),
        Service(name: "api", kind: .api, source: .image("x"), port: nil, settings: needsDatabase),
      ])
  }

  private func startAndFollow(_ project: Project, with engine: ContainerEngine) async -> Project {
    var project = project
    project.queueServices()
    var pace = Pace()
    pace.readyCheck = .milliseconds(5)
    let runner = ProjectRunner(project: project, engine: engine, pace: pace) { _ in }
    await runner.start()
    await runner.follow(AsyncStream { $0.finish() })
    return await runner.project
  }

  @Test func aTakenPortStaysInSight() async throws {
    let listener = try LocalListener()
    defer { listener.stop() }
    let tool = try FakeTool("")
    let project = shop(port: listener.port)
    try await tool.engine().stop(project)
    let followed = await startAndFollow(project, with: tool.engine())
    #expect(followed.conflict?.port == listener.port)
    #expect(followed.service("api")?.state == .waiting)
  }

  @Test func aBusyProjectStaysInSight() async throws {
    let tool = try FakeTool("")
    let engine = tool.engine()
    let project = shop(port: 80)
    try await engine.stop(project)
    let lock = try engine.lock(project)
    defer { lock.release() }
    let followed = await startAndFollow(project, with: engine)
    #expect(followed.services.allSatisfy { $0.state.failure?.title == "shop is already being changed" })
    #expect(try await engine.condition(of: project.services[0], in: project) == .turnedOff)
  }
}
