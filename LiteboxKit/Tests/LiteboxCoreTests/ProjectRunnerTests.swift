import Testing

@testable import LiteboxCore
@testable import LiteboxTestSupport

@Suite(.timeLimit(.minutes(1)))
struct ProjectRunnerTests {
  let engine = FakeEngine()
  let log = StateLog()

  var pace: Pace {
    var pace = Pace()
    pace.readyCheck = .milliseconds(1)
    pace.crashCheck = .milliseconds(5)
    pace.settling = .milliseconds(5)
    pace.longestPortWait = .milliseconds(250)
    return pace
  }

  func service(
    _ name: String, needs: [String] = [], restart: RestartPolicy = .never
  ) -> Service {
    var settings = ServiceSettings()
    settings.dependsOn = needs
    settings.restart = restart
    return Service(name: name, kind: .api, source: .image("x"), port: 80, settings: settings)
  }

  func run(_ services: [Service], for duration: Duration = .milliseconds(500)) async {
    var project = Project(name: "shop", folder: "/shop", servicesInStartOrder: services)
    project.queueServices()
    let runner = ProjectRunner(project: project, engine: engine, pace: pace) { await log.add($0) }
    let running = Task {
      await runner.start()
      await runner.watch()
    }
    try? await Task.sleep(for: duration)
    running.cancel()
    await running.value
  }

  @Test func waitsUntilEachServiceIsReady() async {
    await engine.setReadiness([.notYet, .notYet, .ready], of: "db")
    await run([service("db"), service("web", needs: ["db"])])
    #expect(await log.services.map(\.name) == ["db", "db", "web", "web"])
    #expect(await log.states(of: "db") == [.starting, .running(megabytes: 10)])
    #expect(await engine.starts == ["db", "web"])
  }

  @Test func aFailureHoldsBackOnlyTheServicesThatNeedIt() async throws {
    await engine.setConditions([.stopped(exitCode: 2)], of: "db")
    await run([service("db"), service("api", needs: ["db"]), service("cache")])
    #expect(await engine.starts == ["db", "cache"])
    let failure = try #require(await log.states(of: "db").last?.failure)
    #expect(failure.title == "db stopped with exit code 2")
    #expect(failure.lastLines == ["last line"])
  }

  @Test func aFinishedJobLetsOthersStart() async {
    await engine.setConditions([.stopped(exitCode: 0)], of: "migrate")
    await run([service("migrate", restart: .onFailure), service("web", needs: ["migrate"])])
    #expect(await log.states(of: "migrate").last == .finished)
    #expect(await engine.starts == ["migrate", "web"])
  }

  @Test func saysWhichPortNeverOpened() async {
    await engine.setReadiness([.notYet], of: "web")
    await run([service("web")])
    #expect(await log.states(of: "web").last?.failure?.title == "web didn’t open port 80")
  }

  @Test func aServiceWithoutAKnownPortOnlyNeedsToStayRunning() async {
    await engine.setReadiness([.unknown], of: "worker")
    await run([service("worker")])
    #expect(await log.states(of: "worker").last == .running(megabytes: 10))
  }

  @Test func reportsATakenPortAndOtherErrors() async {
    let conflict = PortConflict(port: 80, owner: PortOwner(program: "nginx", processID: 1), freePort: 81)
    await engine.setError(conflict, of: "web")
    await engine.setError(EngineError.notInstalled, of: "api")
    await run([service("web"), service("api")])
    #expect(await log.states(of: "web").last == .blocked(conflict))
    #expect(await log.states(of: "api").last?.failure?.title == "Apple’s container tool is missing")
  }

  @Test func marksAServiceThatRunsThroughRosetta() async {
    await engine.setPlatform(.intel, of: "old")
    await run([service("old"), service("new")])
    #expect(await log.services.last { $0.name == "old" }?.runsThroughRosetta == true)
    #expect(await log.services.last { $0.name == "new" }?.runsThroughRosetta == false)
  }

  @Test func doesNothingWhileAnotherWindowChangesTheProject() async {
    let busy = FakeEngine(isBusy: true)
    var project = Project(name: "shop", folder: "/shop", servicesInStartOrder: [service("api")])
    project.queueServices()
    await ProjectRunner(project: project, engine: busy, pace: pace) { await log.add($0) }.start()
    #expect(await busy.starts.isEmpty)
    #expect(await log.states(of: "api").last?.failure?.title == "shop is already being changed")
  }
}
