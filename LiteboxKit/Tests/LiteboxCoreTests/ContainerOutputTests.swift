import Foundation
import Testing

@testable import LiteboxCore

struct ContainerOutputTests {
  @Test func readsRunningAndStoppedContainers() throws {
    let containers = try JSONDecoder().decode([ServiceContainer].self, from: Fixture.data("list"))
    let db = try #require(containers.first { $0.service == "db" })
    let web = try #require(containers.first { $0.service == "web" })
    #expect(db.isRunning)
    #expect(db.address == "192.168.66.3")
    #expect(db.configHash == "0a1b2c3d")
    #expect(db.publishes(PortMapping(mac: 39182, container: 5432)))
    #expect(!db.publishes(PortMapping(mac: 39182, container: 5432, isUDP: true)))
    #expect(!web.isRunning)
    #expect(web.address == nil)
  }

  @Test func readsThePlatformAndVolumesOfAContainer() throws {
    let intel = try JSONDecoder().decode([ServiceContainer].self, from: Fixture.data("list-intel"))
    #expect(intel.first?.platform == .intel)
    #expect(intel.first?.volumes == ["zz-core-vol"])
    let usual = try JSONDecoder().decode([ServiceContainer].self, from: Fixture.data("list"))
    #expect(usual.first?.platform == .appleSilicon)
  }

  @Test func readsMemoryInMegabytes() throws {
    let stats = try JSONDecoder().decode([ContainerStats].self, from: Fixture.data("stats"))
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

  @Test func readsThePortsOtherServicesCanReach() {
    let table = """
      sl  local_address rem_address   st tx_queue rx_queue
       0: 00000000:1538 00000000:0000 0A 00000000:00000000
       1: 0100007F:1F90 00000000:0000 0A 00000000:00000000
       2: 0242A8C0:C001 0142A8C0:0050 01 00000000:00000000
       0: 00000000000000000000000000000000:0050 00000000000000000000000000000000:0000 0A 0
      """
    #expect(OpenPorts.ports(in: table) == [5432, 80])
  }

  @Test func readsTheLastExitCodeOfTheRightProcess() {
    let log = """
      2026-12-29T12:24:39.757Z info vminitd: id: shop-db, status: 3 managed process exit
      2026-12-29T12:24:41.100Z info vminitd: id: shop-db, status: 137 managed process exit
      2026-12-29T12:24:42.000Z info vminitd: id: 0b809df9, status: 1 managed process exit
      """
    #expect(ExitCode.last(of: "shop-db", in: log) == 137)
    #expect(ExitCode.last(of: "shop-web", in: log) == nil)
  }
}
