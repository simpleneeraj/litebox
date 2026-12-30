import Foundation
import Testing

@testable import LiteboxCore

struct PortChoicesTests {
  private func blockedProject(on port: Int, freePort: Int) -> Project {
    var settings = ServiceSettings()
    settings.morePorts = [PortMapping(mac: 9000, container: 9001)]
    let db = Service(
      name: "db", kind: .database, source: .image("postgres:17"), port: 5432, settings: settings)
    var project = Project(name: "shop", folder: "/code/shop", servicesInStartOrder: [db])
    project.setState(.blocked(conflict(on: port, freePort: freePort)), of: "db")
    return project
  }

  private func conflict(on port: Int, freePort: Int) -> PortConflict {
    PortConflict(port: port, owner: PortOwner(program: "postgres", processID: 1), freePort: freePort)
  }

  private func arguments(_ project: Project) -> RunArguments {
    RunArguments(service: project.services[0], project: project, hostsFile: URL(filePath: "/hosts"))
  }

  @Test func theLabelKeepsEveryChoice() {
    var choices = PortChoices()
    #expect(choices.label == nil)
    choices.set(.closed, for: 9000)
    choices.set(.moved(to: 5433), for: 5432)
    #expect(choices.label == "5432:5433,9000:closed")
    #expect(PortChoices(label: "5432:5433,9000:closed") == choices)
    #expect(PortChoices(label: "surprise,1:2:3,a:b") == PortChoices())
  }

  @Test func aChosenPortIsPublishedAndSavedOnTheContainer() {
    var project = blockedProject(on: 5432, freePort: 5433)
    let before = arguments(project).configHash
    project.apply(.useFreePort)
    #expect(arguments(project).all.contains("litebox.port-choices=5432:5433"))
    #expect(arguments(project).all.contains("127.0.0.1:5433:5432/tcp"))
    #expect(arguments(project).configHash != before)
  }

  @Test func anExtraPortCanBeClosedWithoutTheMainOne() {
    var project = blockedProject(on: 9000, freePort: 9002)
    project.apply(.keepClosed)
    #expect(project.services[0].publishedPorts == [PortMapping(mac: 5432, container: 5432)])
  }

  @Test func aSecondChoiceStillBelongsToTheComposePort() {
    var project = blockedProject(on: 5432, freePort: 5433)
    project.apply(.useFreePort)
    project.setState(.blocked(conflict(on: 5433, freePort: 5434)), of: "db")
    project.apply(.useFreePort)
    #expect(project.services[0].portChoices.label == "5432:5434")
  }

  @Test func saysWhoHoldsThePort() {
    let conflict = conflict(on: 5432, freePort: 5433)
    #expect(conflict.title == "Port 5432 is taken")
    #expect(conflict.reason(for: "db") == "postgres (process 1) is using it, so db can’t start.")
    let unnamed = PortConflict(port: 5432, owner: nil, freePort: 5433)
    #expect(unnamed.reason(for: "db") == "Another program is using it, so db can’t start.")
  }

  @Test func aChoiceForAnOldComposePortIsIgnored() {
    var project = blockedProject(on: 5432, freePort: 5433)
    project.apply(.tryAgain)
    project = project.withSavedPorts(of: [
      ServiceContainer(
        id: "db", service: "db", isRunning: false, address: nil, startDate: nil, folder: nil,
        configHash: nil, portChoices: PortChoices(label: "6000:6001"))
    ])
    #expect(project.services[0].macPort == 5432)
  }
}
