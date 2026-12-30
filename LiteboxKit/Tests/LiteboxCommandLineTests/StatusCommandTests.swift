import Testing

@testable import LiteboxCommandLine
@testable import LiteboxCore
@testable import LiteboxTestSupport

struct StatusCommandTests {
  @Test func unknownMemoryIsNotShownAsZero() async throws {
    let tester = try CommandTester()
    await tester.engine.setRestoredState(.running(megabytes: nil), of: "web")
    await tester.engine.setWhileMeasuring { throw EngineError.notAnswering }
    try await tester.run("ps")
    #expect(tester.output.hasSuffix("web      running  http://localhost:8080  -"))
    let json = try CommandTester(engine: tester.engine)
    try await json.run("ps", "--json")
    #expect(!json.output.contains("memoryMegabytes"))
  }

  @Test func aProblemComesWithItsReasonAndNextStep() async throws {
    let tester = try CommandTester()
    let web = Service(name: "web", kind: .website, source: .image("nginx"), port: 80)
    await tester.engine.setRestoredState(
      .failed(.stopped(web, exitCode: 1, lastLines: ["wrong password tomato-42"])), of: "web")
    try await tester.run("ps")
    #expect(
      tester.output.hasSuffix(
        """

        web stopped with exit code 1
          wrong password ••••
          Read its last log lines, then restart it. To restart the project, run litebox down, then litebox up.
        """))
  }
}
