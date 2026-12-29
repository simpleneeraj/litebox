import Foundation
import Testing

@testable import LiteboxCore

struct ContainerOutputTests {
  private func fixture(_ name: String) throws -> Data {
    let url = try #require(
      Bundle.module.url(forResource: name, withExtension: "json", subdirectory: "Fixtures"))
    return try Data(contentsOf: url)
  }

  @Test func readsRunningAndStoppedContainers() throws {
    let containers = try JSONDecoder().decode([ServiceContainer].self, from: fixture("list"))
    let db = try #require(containers.first { $0.service == "db" })
    let web = try #require(containers.first { $0.service == "web" })
    #expect(db.isRunning)
    #expect(db.address == "192.168.66.3")
    #expect(db.configHash == "0a1b2c3d")
    #expect(!web.isRunning)
    #expect(web.address == nil)
  }

  @Test func readsMemoryInMegabytes() throws {
    let stats = try JSONDecoder().decode([ContainerStats].self, from: fixture("stats"))
    #expect(stats.first?.megabytes == 120)
  }

  @Test func ignoresUnknownAndMissingFields() throws {
    let json = #"[{"id":"one","surprise":{"a":1},"status":{"state":"paused","new":[]}}]"#
    let containers = try JSONDecoder().decode([ServiceContainer].self, from: Data(json.utf8))
    #expect(containers.first?.id == "one")
    #expect(containers.first?.isRunning == false)
  }

  @Test func namesAMissingTool() async {
    let command = ContainerCommand(executable: URL(filePath: "/nowhere/container"))
    await #expect(throws: EngineError.notInstalled) { try await command.run(["list"]) }
  }

  @Test func errorsLeaveOutTheDownloadProgress() {
    let text = "[1/6] Fetching image [0s]\nError: image not found\n"
    #expect(ContainerCommand.reason(in: text) == "image not found")
    #expect(ContainerCommand.reason(in: " plain \n") == "plain")
  }
}
