import Testing

@testable import LiteboxCore

struct FailedStopTests {
  private let failed = ServiceState.failed(.notStopped(EngineError.notAnswering))

  private func shop(_ states: [ServiceState]) -> Project {
    let names = ["db", "api", "web"]
    var project = Project(
      name: "shop", folder: "/shop",
      servicesInStartOrder: names.map { Service(name: $0, kind: .api, source: .image("x"), port: nil) })
    project.restore(Dictionary(uniqueKeysWithValues: zip(names, states)))
    return project
  }

  @Test func marksEachServiceThatMayStillRun() {
    let earlier = shop([.running(megabytes: 10), .starting, .finished])
    var project = earlier
    project.turnOff()
    project.showFailedStop(startingFrom: earlier, error: EngineError.notAnswering)
    #expect(project.services.map(\.state) == [failed, failed, .off])
  }

  @Test func aFailedRestartMarksOnlyItsService() {
    let earlier = shop([.running(megabytes: 10), .running(megabytes: 10), .off])
    var project = earlier
    project.queueRestart(of: "api")
    project.showFailedStop(of: "api", startingFrom: earlier, error: EngineError.notAnswering)
    #expect(project.services.map(\.state) == [.running(megabytes: 10), failed, .off])
  }

  @Test func aServiceThatWasOffIsNotMarked() {
    let earlier = shop([.off, .off, .off])
    var project = earlier
    project.showFailedStop(of: "api", startingFrom: earlier, error: EngineError.notAnswering)
    #expect(project == earlier)
  }
}
