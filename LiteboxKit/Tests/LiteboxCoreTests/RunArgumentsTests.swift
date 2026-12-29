import Foundation
import Testing

@testable import LiteboxCore

struct RunArgumentsTests {
  private func project(_ port: Int = 5432, folder: String = "/code/shop") -> Project {
    Project(
      name: "My Shop", folder: folder,
      servicesInStartOrder: [
        Service(
          name: "db", kind: .database, source: "postgres:17", port: port,
          environment: ["B": "two words; $(x)", "A": "1"])
      ])
  }

  private func arguments(_ project: Project) -> RunArguments {
    RunArguments(
      service: project.services[0], names: ProjectNames(project),
      hostsFile: URL(filePath: "/support/hosts"))
  }

  @Test func namesAreSafeAndDifferPerFolder() {
    let names = ProjectNames(project())
    #expect(names.network.hasPrefix("litebox-my-shop-"))
    #expect(names.container(for: "db") == "\(names.network)-db")
    #expect(names.network == ProjectNames(project()).network)
    #expect(names.network != ProjectNames(project(folder: "/other/shop")).network)
  }

  @Test func valuesStayWholeArguments() {
    let all = arguments(project()).all
    #expect(all.contains("B=two words; $(x)"))
    #expect(all.contains("127.0.0.1:5432:5432"))
    #expect(all.contains("/support/hosts:/etc/hosts"))
    #expect(all.last == "postgres:17")
  }

  @Test func theHashChangesOnlyWithTheSettings() {
    #expect(arguments(project()).configHash == arguments(project()).configHash)
    #expect(arguments(project()).configHash != arguments(project(5433)).configHash)
  }

  @Test func hostsFileListsOnlyServicesWithAnAddress() {
    let shop = project()
    let hosts = HostsFile(project: shop, names: ProjectNames(shop), support: URL(filePath: "/support"))
    let running = ServiceContainer(
      id: "a", service: "db", isRunning: true, address: "10.0.0.2", configHash: nil)
    let stopped = ServiceContainer(
      id: "b", service: "web", isRunning: false, address: nil, configHash: nil)
    let lines = hosts.text(for: [running, stopped]).split(separator: "\n")
    #expect(lines.contains("10.0.0.2 db"))
    #expect(lines.contains("127.0.1.1 \(ProjectNames(shop).container(for: "db"))"))
    #expect(!lines.contains { $0.hasSuffix(" web") })
  }
}
