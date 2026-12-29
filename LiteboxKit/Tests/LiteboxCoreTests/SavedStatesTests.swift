import Foundation
import Testing

@testable import LiteboxCore

struct SavedStatesTests {
  private func service(_ name: String, needs: [String] = [], restart: RestartPolicy = .never) -> Service {
    var settings = ServiceSettings()
    settings.dependsOn = needs
    settings.restart = restart
    return Service(name: name, kind: .api, source: .image("x"), port: nil, settings: settings)
  }

  private func container(_ service: String, isRunning: Bool, startedAt second: TimeInterval)
    -> ServiceContainer
  {
    ServiceContainer(
      id: service, service: service, isRunning: isRunning, address: nil,
      startDate: Date(timeIntervalSince1970: second), folder: nil, configHash: nil)
  }

  private func states(_ services: [Service], _ containers: [ServiceContainer]) -> SavedStates {
    SavedStates(
      project: Project(name: "shop", folder: "/shop", servicesInStartOrder: services), containers: containers)
  }

  @Test func aJobFromThisStartMayBeFinished() {
    let job = service("job", needs: ["db"])
    let saved = states(
      [service("db"), job],
      [container("db", isRunning: true, startedAt: 10), container("job", isRunning: false, startedAt: 11)])
    #expect(saved.running.map(\.name) == ["db"])
    #expect(saved.mayBeFinished(job))
  }

  @Test func aContainerFromAnEarlierStartIsNotFinished() {
    let web = service("web", needs: ["db"])
    let saved = states(
      [service("db"), web],
      [container("db", isRunning: true, startedAt: 10), container("web", isRunning: false, startedAt: 5)])
    #expect(!saved.mayBeFinished(web))
  }

  @Test func aJobThatARunningServiceNeedsMayBeFinished() {
    let job = service("job")
    let saved = states(
      [job, service("web", needs: ["job"])],
      [container("job", isRunning: false, startedAt: 5), container("web", isRunning: true, startedAt: 10)])
    #expect(saved.mayBeFinished(job))
  }

  @Test func aServiceThatAlwaysRestartsIsNeverFinished() {
    let api = service("api", restart: .always)
    let saved = states(
      [service("db"), api],
      [container("db", isRunning: true, startedAt: 10), container("api", isRunning: false, startedAt: 11)])
    #expect(!saved.mayBeFinished(api))
  }
}
