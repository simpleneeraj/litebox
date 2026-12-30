import Testing

@testable import LiteboxCore
@testable import LiteboxTestSupport

extension FollowingTests {
  @Test func restartsAServiceThatCrashed() async {
    await engine.setConditions([.stopped(exitCode: 1), .stopped(exitCode: 1), .running], of: "api")
    _ = await follow(shop(service("api", restart: .always), states: ["api": .running(megabytes: 10)]))
    #expect(await engine.starts == ["api"])
  }

  @Test func leavesRestartsToARunningCommand() async throws {
    let project = shop(service("api", restart: .always), states: ["api": .running(megabytes: 10)])
    let keeper = try engine.keepRunning(project)
    await engine.setConditions([.stopped(exitCode: 1)], of: "api")
    #expect(await follow(project).phase == .off)
    #expect(await engine.starts.isEmpty)
    keeper.release()
  }

  @Test func leavesAServiceThatIsBackBeforeTheLock() async {
    await engine.setConditions([.stopped(exitCode: 1), .running], of: "api")
    _ = await follow(shop(service("api", restart: .always), states: ["api": .running(megabytes: 10)]))
    #expect(await engine.starts.isEmpty)
  }

  @Test func looksUntilABusyProjectIsFree() async throws {
    let project = shop(service("api"), states: ["api": .running(megabytes: 10)])
    await engine.setConditions([.stopped(exitCode: 1)], of: "api")
    let lock = try engine.lock(project)
    let command = Task {
      while await engine.locks < 5, !Task.isCancelled { try? await Task.sleep(for: .milliseconds(1)) }
      lock.release()
    }
    let failure = await follow(project).service("api")?.state.failure
    command.cancel()
    #expect(failure == .stopped(service("api"), exitCode: 1, lastLines: ["last line"]))
  }

  @Test func othersKnowWhoRestartsTheServices() async {
    let project = shop(service("api"), states: ["api": .running(megabytes: 10)])
    let runner = ProjectRunner(project: project, engine: engine) { _ in }
    let watching = Task { await runner.watch() }
    while !engine.isKeptRunning(project) { try? await Task.sleep(for: .milliseconds(1)) }
    watching.cancel()
    _ = await watching.value
    #expect(!engine.isKeptRunning(project))
  }

  @Test func anOldMeasurementNeverTurnsAServiceOff() async {
    await engine.setRestoredState(.running(megabytes: nil), of: "db")
    var pace = Pace()
    pace.readyCheck = .milliseconds(100)
    let project = shop(service("db"), service("api"))
    let runner = ProjectRunner(project: project, engine: engine, pace: pace) { await log.add($0) }
    let (changes, signal) = AsyncStream.makeStream(of: Void.self)
    await engine.setWhileMeasuring { [engine, log] in
      await engine.setRestoredState(.running(megabytes: nil), of: "api")
      signal.yield()
      while await log.states(of: "api").isEmpty { try? await Task.sleep(for: .milliseconds(1)) }
    }
    let following = Task { await runner.follow(changes) }
    while await log.states(of: "api").count < 2 { try? await Task.sleep(for: .milliseconds(1)) }
    following.cancel()
    signal.finish()
    #expect(await log.states(of: "api").prefix(2) == [.running(megabytes: nil), .running(megabytes: 20)])
  }

  @Test func showsMemoryAfterTheState() async {
    await engine.setRestoredState(.running(megabytes: nil), of: "api")
    var pace = Pace()
    pace.readyCheck = .milliseconds(5)
    let runner = ProjectRunner(project: shop(service("api")), engine: engine, pace: pace) {
      await log.add($0)
    }
    let (changes, signal) = AsyncStream.makeStream(of: Void.self)
    let following = Task { await runner.follow(changes) }
    while await log.services.count < 2 { try? await Task.sleep(for: .milliseconds(1)) }
    following.cancel()
    signal.finish()
    #expect(await log.states(of: "api") == [.running(megabytes: nil), .running(megabytes: 20)])
  }
}
