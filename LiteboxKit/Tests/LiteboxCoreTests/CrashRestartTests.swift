import Testing

@testable import LiteboxCore
@testable import LiteboxTestSupport

struct CrashRestartTests {
  private func shop(port: Int) -> Project {
    Project(
      name: "shop", folder: "/shop",
      servicesInStartOrder: [Service(name: "api", kind: .api, source: .image("x"), port: port)])
  }

  private func tool(state: String, publishedPort: Int) throws -> FakeTool {
    let labels = #"{"litebox.service":"api","litebox.config-hash":"newer"}"#
    let ports = #"[{"hostPort":\#(publishedPort),"containerPort":80,"count":1,"proto":"tcp"}]"#
    let configuration = #"{"labels":\#(labels),"publishedPorts":\#(ports)}"#
    return try FakeTool(
      #"""
      "list --all"*) echo '[{"id":"a","configuration":\#(configuration),"status":{"state":"\#(state)"}}]' ;;
      "image inspect"*) fail "image not found" ;;
      """#)
  }

  @Test func aCrashedContainerWithNewerSettingsIsKept() async throws {
    let listener = try LocalListener()
    defer { listener.stop() }
    let tool = try tool(state: "stopped", publishedPort: 39_231)
    let shop = shop(port: listener.port)
    _ = try await tool.engine().restart(shop.services[0], in: shop)
    #expect(tool.calls(startingWith: "start") == ["start a"])
    #expect(tool.calls(startingWith: "delete").isEmpty)
    #expect(tool.calls(startingWith: "run").isEmpty)
  }

  @Test func aRestartChecksThePortsOfTheContainer() async throws {
    let listener = try LocalListener()
    defer { listener.stop() }
    let tool = try tool(state: "stopped", publishedPort: listener.port)
    let shop = shop(port: 39_231)
    let conflict = await #expect(throws: PortConflict.self) {
      try await tool.engine().restart(shop.services[0], in: shop)
    }
    #expect(conflict?.port == listener.port)
  }

  @Test func aStartUsesTheCurrentSettings() async throws {
    let tool = try tool(state: "stopped", publishedPort: 39_231)
    let shop = shop(port: 39_232)
    _ = try await tool.engine().start(shop.services[0], in: shop)
    #expect(tool.calls(startingWith: "delete") == ["delete --force a"])
    #expect(tool.calls(startingWith: "run").count == 1)
  }

  @Test func aRestartWithoutAContainerMakesOne() async throws {
    let tool = try FakeTool(#""image inspect"*) fail "image not found" ;;"#)
    let shop = shop(port: 39_231)
    _ = try await tool.engine().restart(shop.services[0], in: shop)
    #expect(tool.calls(startingWith: "run").count == 1)
  }

  @Test func aContainerWithOtherSettingsIsNotCheckedWithTheseOnes() async throws {
    let tool = try tool(state: "running", publishedPort: 39_231)
    let shop = shop(port: 80)
    #expect(try await tool.engine().readiness(of: shop.services[0], in: shop) == .unknown)
    #expect(tool.calls(startingWith: "exec").isEmpty)
  }
}
