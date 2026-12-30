import Foundation
import Testing

@testable import LiteboxCore
@testable import LiteboxTestSupport

@Suite(.timeLimit(.minutes(1)))
struct CancelledCommandTests {
  private let log = #""$(dirname "$0")/calls""#

  private func cancel(
    _ tool: FakeTool, once call: String, _ work: @escaping @Sendable () async throws -> Void
  ) async throws {
    let task = Task { try await work() }
    while tool.calls(startingWith: call).isEmpty { try await Task.sleep(for: .milliseconds(5)) }
    task.cancel()
    await #expect(throws: CancellationError.self) { try await task.value }
  }

  @Test func returnsOnlyAfterTheProgramHasEnded() async throws {
    let tool = try FakeTool(
      """
      slow) trap 'sleep 0.3; echo ended >> \(log); exit 1' TERM; echo ready >> \(log)
        sleep 10 >/dev/null 2>&1 & wait ;;
      """)
    let command = ContainerCommand(executable: tool.tool)
    try await cancel(tool, once: "ready") { _ = try await command.run(["slow"]) }
    #expect(tool.calls.last == "ended")
  }

  @Test func aProgramThatIgnoresTheRequestIsEnded() async throws {
    let tool = try FakeTool("slow) trap '' TERM; echo ready >> \(log); exec sleep 30 ;;")
    let command = ContainerCommand(executable: tool.tool, patience: .milliseconds(50))
    let start = ContinuousClock.now
    try await cancel(tool, once: "ready") { _ = try await command.run(["slow"]) }
    #expect(start.duration(to: .now) < .seconds(20))
  }

  @Test func aContainerThatIsBeingStartedIsNeverLeftUnknown() async throws {
    let tool = try FakeTool(
      """
      "image inspect"*) fail missing ;;
      "run "*) sleep 0.3; echo created >> \(log) ;;
      """)
    let api = Service(name: "api", kind: .api, source: .image("x"), port: nil)
    let shop = Project(name: "shop", folder: "/shop", servicesInStartOrder: [api])
    try await cancel(tool, once: "run") { try await tool.engine().start(api, in: shop) }
    #expect(tool.calls.contains("created"))
  }
}
