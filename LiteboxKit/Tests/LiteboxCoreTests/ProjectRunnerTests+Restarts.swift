import Testing

@testable import LiteboxCore
@testable import LiteboxTestSupport

extension ProjectRunnerTests {
  @Test func stopsAfterFiveCrashesInAMinute() async throws {
    await engine.setConditions([.stopped(exitCode: 1)], of: "api")
    await run([service("api", restart: .onFailure)])
    #expect(await engine.starts.count == 5)
    #expect(await log.states(of: "api").last?.failure?.title == "api stopped 5 times in a minute")
  }

  @Test func restartsAServiceThatCrashesLater() async {
    await engine.setConditions([.running, .stopped(exitCode: 1), .stopped(exitCode: 1), .running], of: "api")
    await run([service("api", restart: .always)])
    #expect(await engine.starts == ["api", "api"])
    #expect(await log.states(of: "api").last == .running(megabytes: 10))
  }

  @Test func neverRestartsAServiceSomeoneTurnedOff() async {
    await engine.setConditions([.running, .turnedOff], of: "api")
    await run([service("api", restart: .always)])
    #expect(await engine.starts == ["api"])
    #expect(await log.states(of: "api").last == .off)
  }

  @Test func leavesACrashedServiceAloneWithoutARestartSetting() async {
    await engine.setConditions([.running, .stopped(exitCode: 1)], of: "api")
    await run([service("api")])
    #expect(await engine.starts == ["api"])
    #expect(await log.states(of: "api").last?.failure != nil)
  }

  @Test func restartsACrashedServiceBeforeStartingWhatNeedsIt() async {
    var project = Project(
      name: "shop", folder: "/shop",
      servicesInStartOrder: [service("db", restart: .always), service("api", needs: ["db"])])
    project.restore(["db": .running(megabytes: 10)])
    project.queueServices()
    await engine.setConditions([.stopped(exitCode: 1), .running], of: "db")
    let runner = ProjectRunner(project: project, engine: engine, pace: pace) { await log.add($0) }
    let running = Task {
      await runner.start()
      await runner.watch()
    }
    try? await Task.sleep(for: .milliseconds(500))
    running.cancel()
    await running.value
    #expect(await engine.starts == ["db", "api"])
  }

  @Test func oldCrashesAreForgotten() {
    var history = RestartHistory()
    let start = ContinuousClock.now
    let answers = [0, 1, 2, 3, 120, 121].map { history.allowsRestart(afterStopAt: start + .seconds($0)) }
    #expect(answers == [true, true, true, true, true, true])
  }
}
