import Testing

@testable import LiteboxCore
@testable import LiteboxTestSupport

@MainActor
@Suite(.timeLimit(.minutes(1)))
struct ProjectTasksTests {
  private let engine = FakeEngine()
  private let log = StateLog()
  private let tasks = ProjectTasks()
  private let shop = Project(
    name: "shop", folder: "/shop",
    servicesInStartOrder: [Service(name: "api", kind: .api, source: .image("x"), port: 80)])

  private func runner() -> ProjectRunner {
    var pace = Pace()
    pace.readyCheck = .milliseconds(5)
    return ProjectRunner(project: shop, engine: engine, pace: pace) { [log] in await log.add($0) }
  }

  private func waitUntil(_ isDone: () async -> Bool) async {
    while await !isDone() { try? await Task.sleep(for: .milliseconds(1)) }
  }

  @Test func followingIsNotAChange() async {
    #expect(!tasks.hasTask(for: shop.id))
    tasks.follow(shop.id) { nil }
    #expect(tasks.hasTask(for: shop.id))
    #expect(!tasks.isChanging(shop.id))
  }

  @Test func aStopCountsWhileItWaitsForTheCancelledStart() async {
    let (stopMayEnd, endStop) = AsyncStream.makeStream(of: Void.self)
    var hasStartEnded = false
    var hasStopBegun = false
    tasks.change(shop.id) {
      try? await Task.sleep(for: .seconds(30))
      hasStartEnded = true
      return nil
    }
    tasks.change(shop.id) {
      hasStopBegun = hasStartEnded
      for await _ in stopMayEnd {}
      return nil
    }
    await waitUntil { hasStopBegun }
    #expect(tasks.isChanging(shop.id))
    endStop.finish()
    await waitUntil { !tasks.isChanging(shop.id) }
  }

  @Test func looksAgainAfterAChangeIsDone() async {
    tasks.change(shop.id) { runner() }
    await waitUntil { !tasks.isChanging(shop.id) }
    await engine.setRestoredState(.running(megabytes: 10), of: "api")
    await waitUntil {
      tasks.lookAgain(at: shop.id)
      return await !log.services.isEmpty
    }
    #expect(await log.states(of: "api").first == .running(megabytes: 10))
    tasks.follow(shop.id) { nil }
  }
}
