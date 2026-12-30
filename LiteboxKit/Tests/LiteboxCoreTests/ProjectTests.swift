import Testing

@testable import LiteboxCore

struct ProjectTests {
  private let conflict = PortConflict(
    port: 5432, owner: PortOwner(program: "postgres", processID: 812), freePort: 5433)

  private func makeProject() -> Project {
    Project(
      name: "shop", folder: "~/shop",
      servicesInStartOrder: [
        Service(name: "db", kind: .database, source: .image("postgres:17"), port: 5432),
        Service(name: "web", kind: .website, source: .build(BuildSettings(folder: "./web")), port: 3000),
      ])
  }

  private func makeBlockedProject() -> Project {
    var project = makeProject()
    project.queueServices()
    project.setState(.blocked(conflict), of: "db")
    return project
  }

  @Test func startsOff() {
    #expect(makeProject().phase == .off)
  }

  @Test func countsReadyServicesWhileStarting() {
    var project = makeProject()
    project.queueServices()
    #expect(project.phase == .starting(ready: 0))
    project.setState(.running(megabytes: 96), of: "db")
    #expect(project.phase == .starting(ready: 1))
  }

  @Test func runsWhenEveryServiceRuns() {
    var project = makeProject()
    project.setState(.running(megabytes: 96), of: "db")
    project.setState(.running(megabytes: 212), of: "web")
    #expect(project.phase == .running)
    #expect(project.megabytes == 308)
    project.restore(["db": .running(megabytes: nil), "web": .running(megabytes: nil)])
    #expect(project.megabytes == nil)
  }

  @Test func aStartThatWasCutShortIsPartlyRunning() {
    var project = makeProject()
    project.restore(["db": .running(megabytes: 96)])
    #expect(project.phase == .partlyRunning(ready: 1))
    project.queueServices()
    #expect(project.phase == .starting(ready: 1))
  }

  @Test func queueingKeepsRunningServices() {
    var project = makeProject()
    project.setState(.running(megabytes: 96), of: "db")
    project.queueServices()
    #expect(project.service("db")?.state == .running(megabytes: 96))
    #expect(project.service("web")?.state == .waiting)
  }

  @Test func aRestartAlsoQueuesWhatWasStillStarting() {
    var project = makeProject()
    project.restore(["db": .running(megabytes: 96), "web": .starting])
    project.queueRestart(of: "db")
    #expect(project.services.map(\.state) == [.waiting, .waiting])
    project.restore(["db": .running(megabytes: 96)])
    project.queueRestart(of: "db")
    #expect(project.services.map(\.state) == [.waiting, .off])
  }

  @Test func turningOffStopsEverything() {
    var project = makeBlockedProject()
    project.turnOff()
    #expect(project.phase == .off)
  }

  @Test func aTakenPortBlocksTheProject() {
    let project = makeBlockedProject()
    #expect(project.phase == .blocked)
    #expect(project.conflict == conflict)
  }

  @Test func aFreePortChangesOnlyTheMacAddress() {
    var project = makeBlockedProject()
    project.apply(.useFreePort)
    #expect(project.service("db")?.addressFromMac == "postgres://localhost:5433")
    #expect(project.service("db")?.addressFromServices == "postgres://db:5432")
    #expect(project.conflict == nil)
  }

  @Test func aClosedPortLeavesNoMacAddress() {
    var project = makeBlockedProject()
    project.apply(.keepClosed)
    #expect(project.service("db")?.addressFromMac == nil)
    #expect(project.service("db")?.addressFromServices == "postgres://db:5432")
  }

  @Test func tryingAgainKeepsThePort() {
    var project = makeBlockedProject()
    project.apply(.tryAgain)
    #expect(project.service("db")?.macPort == 5432)
  }

  @Test func onlyAServiceThatIsUpCanHaveAShell() {
    let failure = ServiceFailure(title: "api didn’t open port 3000", nextStep: "", lastLines: [])
    let open: [ServiceState] = [.starting, .running(megabytes: 1), .failed(failure)]
    let closed: [ServiceState] = [.off, .waiting, .finished, .blocked(conflict)]
    #expect(open.allSatisfy { $0.mayHaveRunningContainer })
    #expect(!closed.contains { $0.mayHaveRunningContainer })
  }

  @Test func theWebsiteIsTheOneToOpen() {
    #expect(makeProject().website?.name == "web")
  }
}
