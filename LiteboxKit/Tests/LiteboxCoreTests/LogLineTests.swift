import Testing

@testable import LiteboxCore
@testable import LiteboxTestSupport

struct LogLineTests {
  @Test func bothWaysOfReadingALogGiveTheSameLines() async throws {
    let tool = try FakeTool(#""logs "*) printf 'a\r\nb\n\n  c\r\n' ;;"#)
    let api = Service(name: "api", kind: .api, source: .image("x"), port: nil)
    let shop = Project(name: "shop", folder: "/shop", servicesInStartOrder: [api])
    let engine = tool.engine()
    #expect(try await engine.lastLines(200, of: api, in: shop) == ["a", "b", "", "  c"])
    #expect(await engine.logs(of: api, in: shop).reduce(into: []) { $0.append($1) } == ["a", "b", "", "  c"])
    #expect(tool.calls(startingWith: "logs --follow -n \(LogLimit.shownLines) ").count == 1)
  }

  @Test func anEmptyLogHasNoLines() async throws {
    let api = Service(name: "api", kind: .api, source: .image("x"), port: nil)
    let shop = Project(name: "shop", folder: "/shop", servicesInStartOrder: [api])
    let tool = try FakeTool("")
    #expect(try await tool.engine().lastLines(200, of: api, in: shop).isEmpty)
  }
}
