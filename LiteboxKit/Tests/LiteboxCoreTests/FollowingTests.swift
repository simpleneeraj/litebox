import Testing

@testable import LiteboxCore
@testable import LiteboxTestSupport

@Suite(.timeLimit(.minutes(1)))
struct FollowingTests {
  let engine = FakeEngine()
  let log = StateLog()
  let conflict = PortConflict(port: 80, owner: nil, freePort: 81)

  func service(_ name: String, needs: [String] = [], restart: RestartPolicy = .never) -> Service {
    var settings = ServiceSettings()
    settings.dependsOn = needs
    settings.restart = restart
    return Service(name: name, kind: .api, source: .image("x"), port: 80, settings: settings)
  }

  func shop(_ services: Service..., states: [String: ServiceState] = [:]) -> Project {
    var project = Project(name: "shop", folder: "/shop", servicesInStartOrder: services)
    project.restore(states)
    return project
  }

  func follow(_ project: Project, changes: Int = 0) async -> Project {
    var pace = Pace()
    pace.readyCheck = .milliseconds(5)
    pace.settling = .milliseconds(5)
    pace.longestPortWait = .milliseconds(60)
    let runner = ProjectRunner(project: project, engine: engine, pace: pace) { await log.add($0) }
    let (stream, signal) = AsyncStream.makeStream(of: Void.self)
    for _ in 0..<changes { signal.yield() }
    signal.finish()
    await runner.follow(stream)
    return await runner.project
  }

  @Test func showsAServiceSomeoneElseStarted() async {
    await engine.setRestoredState(.running(megabytes: 10), of: "api")
    #expect(await follow(shop(service("api"))).phase == .running)
    #expect(await engine.starts.isEmpty)
  }

  @Test func showsNothingNewWhileNothingChanges() async {
    _ = await follow(shop(service("api")), changes: 3)
    #expect(await log.services.isEmpty)
  }

  @Test func showsThePortSomeoneElseChose() async {
    await engine.setRestoredState(.running(megabytes: 10), of: "api")
    await engine.setSavedPorts("80:81", of: "api")
    let project = await follow(shop(service("api"), states: ["api": .blocked(conflict)]))
    #expect(project.service("api")?.macPort == 81)
    #expect(project.phase == .running)
  }

  @Test func onlyWatchesAStartItDidNotMake() async {
    await engine.setRestoredState(.waiting, of: "api")
    let project = await follow(shop(service("api")))
    #expect(await log.states(of: "api").first == .starting)
    #expect(await engine.starts.isEmpty)
    #expect(await engine.locks == 0)
    #expect(project.phase == .blocked)
  }

  @Test func showsAStopFromSomeoneElse() async {
    await engine.setConditions([.turnedOff], of: "api")
    let states: [ServiceState] = [
      .running(megabytes: 10), .starting, .finished, .blocked(conflict),
      .failed(.stopped(service("api"), exitCode: 1, lastLines: [])),
    ]
    for state in states {
      let project = await follow(shop(service("api", restart: .always), states: ["api": state]))
      #expect(project.phase == .off)
    }
    #expect(await engine.starts.isEmpty)
  }

  @Test func keepsAFailedStopInSight() async {
    let failure = ServiceFailure.notStopped(EngineError.projectBusy("shop"))
    await engine.setRestoredState(.running(megabytes: 10), of: "api")
    let project = await follow(shop(service("api"), states: ["api": .failed(failure)]), changes: 2)
    #expect(project.service("api")?.state.failure == failure)
  }

  @Test func forgetsAnOldFailureOnceTheServiceRuns() async {
    let failure = ServiceFailure.engine(EngineError.projectBusy("shop"))
    await engine.setRestoredState(.running(megabytes: 10), of: "api")
    #expect(await follow(shop(service("api"), states: ["api": .failed(failure)])).phase == .running)
  }

  @Test func turnsEverythingOffWithTheTool() async {
    await engine.setRestoreError(EngineError.turnedOff)
    await engine.setStatus(.unanswered(isFirstStart: false))
    let project = shop(service("api"), states: ["api": .running(megabytes: 10)])
    #expect(await follow(project).phase == .running)
    await engine.setStatus(.stopped(isFirstStart: false))
    #expect(await follow(project).phase == .off)
  }

  @Test func nothingWaitsForAServiceThatIsReady() async {
    await engine.setRestoredState(.running(megabytes: 10), of: "db")
    let project = shop(service("db"), service("api", needs: ["db"]), states: ["api": .waiting])
    #expect(await follow(project).service("api")?.state == .off)
  }
}
