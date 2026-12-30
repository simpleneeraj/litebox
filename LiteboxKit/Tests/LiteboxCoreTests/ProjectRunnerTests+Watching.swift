import Testing

@testable import LiteboxCore
@testable import LiteboxTestSupport

extension ProjectRunnerTests {
  private func watch(_ services: [Service], states: [String: ServiceState], isDone: () async -> Bool) async {
    var project = Project(name: "shop", folder: "/shop", servicesInStartOrder: services)
    project.restore(states)
    let runner = ProjectRunner(project: project, engine: engine, pace: pace) { await log.add($0) }
    let watching = Task { await runner.watch() }
    while await !isDone() { try? await Task.sleep(for: .milliseconds(1)) }
    watching.cancel()
    _ = await watching.value
  }

  @Test func restartsAServiceThatWasStartedElsewhere() async {
    await engine.setRunning(["db", "api"])
    await engine.setConditions([.running, .stopped(exitCode: 1), .stopped(exitCode: 1), .running], of: "api")
    let conflict = PortConflict(port: 80, owner: nil, freePort: 81)
    await watch(
      [service("db"), service("api", restart: .always)],
      states: ["db": .running(megabytes: 10), "api": .blocked(conflict)]
    ) { await engine.restarts == ["api"] }
    #expect(await log.states(of: "api").first == .running(megabytes: nil))
  }

  @Test func leavesAServiceThatIsNotReadyToWhoStartedIt() async {
    await engine.setRunning(["db", "api"])
    await engine.setReadiness([.notYet, .notYet, .ready], of: "api")
    await watch([service("db"), service("api")], states: ["db": .running(megabytes: 10)]) {
      await !log.services.isEmpty
    }
    #expect(await engine.readiness["api"] == [.ready])
  }

  @Test func neverStartsAWaitingServiceWhileWatching() async {
    var checks = 0
    await engine.setRunning(["db"])
    await watch(
      [service("db"), service("api", needs: ["db"])],
      states: ["db": .running(megabytes: 10), "api": .waiting]
    ) {
      checks += 1
      return checks > 50
    }
    #expect(await engine.starts.isEmpty)
  }
}
