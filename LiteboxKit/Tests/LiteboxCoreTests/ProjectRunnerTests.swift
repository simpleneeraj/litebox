import Testing

@testable import LiteboxCore

@Suite(.timeLimit(.minutes(1)))
struct ProjectRunnerTests {
  private let engine = FakeEngine()
  private let log = StateLog()

  private var pace: Pace {
    var pace = Pace()
    pace.readyCheck = .milliseconds(1)
    pace.crashCheck = .milliseconds(5)
    pace.settling = .milliseconds(5)
    pace.longestPortWait = .milliseconds(40)
    return pace
  }

  private func service(
    _ name: String, needs: [String] = [], restart: RestartPolicy = .never
  ) -> Service {
    var settings = ServiceSettings()
    settings.dependsOn = needs
    settings.restart = restart
    return Service(name: name, kind: .api, source: .image("x"), port: 80, settings: settings)
  }

  private func run(_ services: [Service], for duration: Duration = .milliseconds(150)) async {
    var project = Project(name: "shop", folder: "/shop", servicesInStartOrder: services)
    project.queueServices()
    let runner = ProjectRunner(project: project, engine: engine, pace: pace) { await log.add($0) }
    let running = Task { await runner.run() }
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

  @Test func stopsAfterFiveCrashesInAMinute() async throws {
    await engine.setConditions([.stopped(exitCode: 1)], of: "api")
    await run([service("api", restart: .onFailure)])
    #expect(await engine.starts.count == 5)
    #expect(await log.states(of: "api").last?.failure?.title == "api stopped 5 times in a minute")
  }

  @Test func restartsAServiceThatCrashesLater() async {
    await engine.setConditions([.running, .stopped(exitCode: 1), .running], of: "api")
    await run([service("api", restart: .always)])
    #expect(await engine.starts == ["api", "api"])
    #expect(await log.states(of: "api").last == .running(megabytes: 10))
  }

  @Test func leavesACrashedServiceAloneWithoutARestartSetting() async {
    await engine.setConditions([.running, .stopped(exitCode: 1)], of: "api")
    await run([service("api")])
    #expect(await engine.starts == ["api"])
    #expect(await log.states(of: "api").last?.failure != nil)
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

  @Test func aStartLoadsTheSavedPort() async {
    await engine.setSavedPorts("80:81", of: "web")
    await run([service("web")])
    #expect(await engine.startedPorts == [81])
    #expect(await log.services.last?.macPort == 81)
  }

  @Test func aNewChoiceWinsOverTheSavedPort() async {
    await engine.setSavedPorts("80:81", of: "web")
    var web = service("web")
    web.choose(.moved(to: 82), insteadOf: 80)
    await run([web])
    #expect(await engine.startedPorts == [82])
  }

  @Test func nothingStartsWhenSavedPortsCannotBeRead() async {
    await engine.setSavedPortsError(EngineError.notInstalled)
    await run([service("web")])
    #expect(await engine.starts.isEmpty)
    #expect(await log.services.last?.state.failure != nil)
  }

  @Test func restartsACrashedServiceBeforeStartingWhatNeedsIt() async {
    var project = Project(
      name: "shop", folder: "/shop",
      servicesInStartOrder: [service("db", restart: .always), service("api", needs: ["db"])])
    project.restore(["db": .running(megabytes: 10)])
    project.queueServices()
    await engine.setConditions([.stopped(exitCode: 1), .running], of: "db")
    let runner = ProjectRunner(project: project, engine: engine, pace: pace) { await log.add($0) }
    let running = Task { await runner.run() }
    try? await Task.sleep(for: .milliseconds(150))
    running.cancel()
    await running.value
    #expect(await engine.starts == ["db", "api"])
  }

  @Test func doesNothingWhileAnotherWindowChangesTheProject() async {
    let busy = FakeEngine(isBusy: true)
    var project = Project(name: "shop", folder: "/shop", servicesInStartOrder: [service("api")])
    project.queueServices()
    await ProjectRunner(project: project, engine: busy, pace: pace) { await log.add($0) }.run()
    #expect(await busy.starts.isEmpty)
    #expect(await log.states(of: "api").last?.failure?.title == "shop is already being changed")
  }

  @Test func oldCrashesAreForgotten() {
    var history = RestartHistory()
    let start = ContinuousClock.now
    let answers = [0, 1, 2, 3, 120, 121].map { history.allowsRestart(afterStopAt: start + .seconds($0)) }
    #expect(answers == [true, true, true, true, true, true])
  }
}
