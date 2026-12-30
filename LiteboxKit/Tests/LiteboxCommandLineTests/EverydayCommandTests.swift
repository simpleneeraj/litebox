import ArgumentParser
import Testing

@testable import LiteboxCommandLine
@testable import LiteboxCore
@testable import LiteboxTestSupport

struct EverydayCommandTests {
  @Test func psListsEveryService() async throws {
    let tester = try CommandTester()
    await tester.engine.setRestoredState(.running(megabytes: 10), of: "web")
    try await tester.run("ps")
    #expect(
      tester.output == """
        SERVICE  STATE    ADDRESS                MEMORY
        db       off      -                      -
        web      running  http://localhost:8080  10 MB
        """)
  }

  @Test func psWorksWhileTheToolIsOffAndPrintsStableNames() async throws {
    let tester = try CommandTester()
    await tester.engine.setStatus(.stopped(isFirstStart: false))
    try await tester.run("ps", "--json")
    #expect(try Set(tester.json().keys) == ["name", "folder", "services"])
    let services = try #require(try tester.json()["services"] as? [[String: Any]])
    #expect(services.map { $0["state"] as? String } == ["off", "off"])
    #expect(services.last?["addressFromServices"] as? String == "http://web:80")
    #expect(!tester.output.contains("tomato-42"))
    #expect(await tester.engine.serviceStarts == 0)
  }

  @Test func logsPrintOneServiceOrAll() async throws {
    let tester = try CommandTester()
    await tester.engine.setRunning(["web", "db"])
    try await tester.run("logs", "web")
    try await tester.run("logs", "web", "-f")
    try await tester.run("logs")
    #expect(tester.output == "last line\nnew line\ndb  | last line\nweb | last line")
  }

  @Test func logsAsJSONPrintOneObjectPerLine() async throws {
    let tester = try CommandTester()
    await tester.engine.setRunning(["web"])
    try await tester.run("logs", "--json")
    #expect(tester.output == #"{"service":"web","text":"last line"}"#)
  }

  @Test func logsAndShellExplainWhatIsMissing() async throws {
    let tester = try CommandTester()
    let unknown = await #expect(throws: ServiceFailure.self) { try await tester.run("logs", "api") }
    #expect(unknown?.lastLines == ["The Compose file has db, web."])
    let neverStarted = await #expect(throws: ServiceFailure.self) { try await tester.run("logs", "web") }
    #expect(neverStarted?.title == "web has no log yet")
    await #expect(throws: EngineError.notRunning(service: "web")) { try await tester.run("shell", "web") }
  }

  @Test func shellAttachesToTheService() async throws {
    let tester = try CommandTester()
    await tester.engine.setRunning(["web"])
    try await tester.run("shell", "web")
    #expect(tester.attachedShells.map(\.program) == ["container"])
  }

  @Test func openUsesTheSavedPort() async throws {
    let tester = try CommandTester()
    await tester.engine.setRunning(["web", "db"])
    await tester.engine.setSavedPorts("8080:8081", of: "web")
    try await tester.run("open")
    #expect(tester.openedAddresses == ["http://localhost:8081"])
    await #expect(throws: ServiceFailure.self) { try await tester.run("open", "db") }
  }

  @Test func openNeedsARunningSite() async throws {
    let tester = try CommandTester()
    await #expect(throws: EngineError.notRunning(service: "web")) { try await tester.run("open") }
    #expect(tester.openedAddresses.isEmpty)
  }

  @Test func doctorFailsOnlyForProblems() async throws {
    let tester = try CommandTester()
    try await tester.run("doctor")
    #expect(tester.output.contains("✓  Services can reach each other by name"))
    let broken = try CommandTester()
    await broken.engine.setStatus(.missing)
    await #expect(throws: ExitCode.failure) { try await broken.run("doctor", "--json") }
    let checks = try #require(try broken.json()["checks"] as? [[String: Any]])
    #expect(
      checks.map { $0["result"] as? String } == ["passed", "passed", "failed", "notChecked", "notChecked"])
  }

  @Test func anErrorSaysWhatHappenedWhyAndTheNextStep() {
    #expect(
      CommandError(EngineError.notRunning(service: "web")).localizedDescription == """
        web isn’t running
          This works only while the service runs.
          Start the project, then try again.
        """)
  }
}
