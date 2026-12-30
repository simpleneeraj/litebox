import Testing

@testable import LiteboxCore
@testable import LiteboxTestSupport

struct MemoryTests {
  private let services = ["api", "web", "old"].map {
    Service(name: $0, kind: .api, source: .image("x"), port: nil)
  }

  @Test func asksForEveryRunningServiceAtOnce() async throws {
    var shop = Project(name: "shop", folder: "/shop", servicesInStartOrder: services)
    shop.restore(["api": .running(megabytes: nil), "web": .running(megabytes: nil)])
    let network = ProjectNames(shop).network
    let tool = try FakeTool(
      """
      "stats "*) echo '[{"id":"\(network)-web","memoryUsageBytes":2097152},{"id":"\(network)-api"},{"id":"x"}]' ;;
      """)
    let measured = try await tool.engine().measured(shop)
    #expect(measured.service("web")?.state == .running(megabytes: 2))
    #expect(measured.service("api")?.state == .running(megabytes: nil))
    #expect(measured.service("old")?.state == .off)
    #expect(tool.calls == ["stats --no-stream --format json \(network)-api \(network)-web"])
  }

  @Test func asksNothingWhenNothingRuns() async throws {
    let tool = try FakeTool("")
    let shop = Project(name: "shop", folder: "/shop", servicesInStartOrder: services)
    #expect(try await tool.engine().measured(shop) == shop)
    #expect(tool.calls.isEmpty)
  }
}
