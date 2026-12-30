import Foundation
import Testing

@testable import LiteboxCore
@testable import LiteboxTestSupport

struct StoppedServicesTests {
  private let api = Service(name: "api", kind: .api, source: .image("x"), port: nil)
  private var shop: Project { Project(name: "shop", folder: "/shop", servicesInStartOrder: [api]) }

  private func tool(stop: String = ":") throws -> FakeTool {
    let state = #"$(grep -q "^stop" "$(dirname "$0")/calls" && echo stopped || echo running)"#
    return try FakeTool(
      """
      "list "*) echo '[{"id":"a","configuration":{"labels":{"litebox.service":"api"}},"status":{"state":"'"\(state)"'"}}]' ;;
      "stop "*) \(stop) ;;
      "logs --boot"*) echo "managed process exit [exitCode=1, id=a]" ;;
      """)
  }

  @Test func aStopIsKnownToEveryOtherWindowAndCommand() async throws {
    let tool = try tool()
    #expect(try await tool.engine().condition(of: api, in: shop) == .running)
    try await tool.engine().stop([api], in: shop)
    #expect(try await tool.engine().condition(of: api, in: shop) == .turnedOff)
  }

  @Test func aStopAlsoCountsForAServiceThatJustCrashed() async throws {
    let web = Service(name: "web", kind: .website, source: .image("x"), port: nil)
    let shop = Project(name: "shop", folder: "/shop", servicesInStartOrder: [api, web])
    let tool = try tool()
    try await tool.engine().stop(shop)
    #expect(try await tool.engine().condition(of: web, in: shop) == .turnedOff)
  }

  @Test func aStopIsRememberedWhenNothingRuns() async throws {
    let tool = try FakeTool("")
    try await tool.engine().stop(shop)
    #expect(try await tool.engine().condition(of: api, in: shop) == .turnedOff)
    #expect(tool.calls(startingWith: "stop").isEmpty)
  }

  @Test func aStopIncludesServicesThatLeftTheComposeFile() async throws {
    let tool = try tool()
    let renamed = Project(name: "shop", folder: "/shop", servicesInStartOrder: [])
    try await tool.engine().stop(renamed)
    #expect(tool.calls(startingWith: "stop") == ["stop a"])
    #expect(try await tool.engine().condition(of: api, in: shop) == .turnedOff)
  }

  @Test func aFailedStopIsNotRemembered() async throws {
    let tool = try tool(stop: "fail busy")
    await #expect(throws: EngineError.self) { try await tool.engine().stop([api], in: shop) }
    #expect(try await tool.engine().condition(of: api, in: shop) != .turnedOff)
  }

  @Test func aStartForgetsTheStop() throws {
    let support = URL.temporaryDirectory.appending(path: UUID().uuidString)
    defer { try? FileManager.default.removeItem(at: support) }
    let stopped = StoppedServices(project: shop, support: support)
    try stopped.add(["api", "web"])
    try stopped.remove(["api"])
    #expect(stopped.names == ["web"])
  }

  @Test func aShellNeedsARunningServiceWithAShell() async throws {
    let healthy = try tool()
    let shell = try await healthy.engine().shell(in: api, of: shop, hasTerminal: true)
    #expect(shell.arguments == ["exec", "--interactive", "--tty", "a", "sh"])
    let tool = try FakeTool(
      """
      "list "*) echo '[{"id":"a","configuration":{"labels":{"litebox.service":"api"}},"status":{"state":"running"}}]' ;;
      "exec "*) fail "not found" ;;
      """)
    await #expect(throws: EngineError.noShell(service: "api")) {
      try await tool.engine().shell(in: api, of: shop, hasTerminal: false)
    }
  }
}
