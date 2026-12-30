import ArgumentParser
import Testing

@testable import LiteboxCommandLine
@testable import LiteboxCore
@testable import LiteboxTestSupport

@Suite(.timeLimit(.minutes(1)))
struct UpCommandTests {
  private let conflict = PortConflict(
    port: 8080, owner: PortOwner(program: "nginx", processID: 7), freePort: 8081)

  @Test func detachedStartsInOrderPrintsAddressesAndReturns() async throws {
    let tester = try CommandTester()
    try await tester.run("up", "--detach")
    #expect(await tester.engine.starts == ["db", "web"])
    #expect(tester.output == "web  http://localhost:8080")
    #expect(tester.noteText.contains("Run litebox down to stop it."))
    #expect(await tester.engine.stops.isEmpty)
  }

  @Test func staysOpenUntilInterruptedThenStopsAndKeepsData() async throws {
    let tester = try CommandTester()
    let command = Task { try await tester.run("up") }
    while !tester.noteText.contains("Press Ctrl-C to stop it") { try await Task.sleep(for: .milliseconds(5)) }
    #expect(await tester.engine.stops.isEmpty)
    command.cancel()
    await #expect(throws: ExitCode.interrupted) { try await command.value }
    #expect(await tester.engine.stops == [["db", "web"]])
    #expect(await tester.engine.removedVolumes.isEmpty)
    #expect(tester.noteText.hasSuffix("Stopped. Its data is kept."))
  }

  @Test func anInterruptedStartStopsWhatItStarted() async throws {
    let tester = try CommandTester()
    await tester.engine.setReadiness([.notYet], of: "db")
    let command = Task { try await tester.run("up", "--detach") }
    while await tester.engine.starts.isEmpty { try await Task.sleep(for: .milliseconds(5)) }
    command.cancel()
    await #expect(throws: ExitCode.interrupted) { try await command.value }
    #expect(await tester.engine.stops == [["db", "web"]])
    #expect(await tester.engine.starts == ["db"])
  }

  @Test func endsWhenTheProjectIsStoppedElsewhere() async throws {
    let tester = try CommandTester()
    for service in ["web", "db"] {
      await tester.engine.setConditions([.running, .turnedOff], of: service)
    }
    try await tester.run("up")
    #expect(tester.noteText.hasSuffix("Nothing in \(tester.folder.lastPathComponent) is running any more."))
    #expect(await tester.engine.starts == ["db", "web"])
  }

  @Test func jsonIsTheOnlyOutputAndHidesSecrets() async throws {
    let tester = try CommandTester()
    let failure = ServiceFailure(
      title: "db stopped", nextStep: "Read tomato-42", lastLines: ["got tomato-42"])
    await tester.engine.setError(failure, of: "db")
    await #expect(throws: ExitCode.failure) { try await tester.run("up", "--detach", "--json") }
    let services = try #require(try tester.json()["services"] as? [[String: Any]])
    #expect(services.map { $0["state"] as? String } == ["failed", "waiting"])
    #expect(!(tester.output + tester.noteText).contains("tomato-42"))
    #expect(tester.noteText.contains("web wasn’t started, because it needs db."))
  }

  @Test func aTakenPortIsMovedAfterAYes() async throws {
    let tester = try CommandTester(answers: [true])
    await tester.engine.setError(conflict, of: "web", onPort: 8080)
    try await tester.run("up", "--detach")
    #expect(tester.noteText.contains("nginx (process 7) is using it"))
    #expect(tester.askedQuestions == ["Use port 8081 instead?"])
    #expect(tester.output == "web  http://localhost:8081")
  }

  @Test func aTakenPortFailsWithoutATerminalUnlessAFlagAcceptsIt() async throws {
    let tester = try CommandTester()
    await tester.engine.setError(conflict, of: "web", onPort: 8080)
    await #expect(throws: ExitCode.failure) { try await tester.run("up", "--detach") }
    #expect(tester.noteText.contains("litebox up --free-ports to use port 8081"))
    try await tester.run("up", "--detach", "--free-ports")
    #expect(tester.output == "web  http://localhost:8081")
  }

  @Test func aFullDiskAsksBeforeDownloading() async throws {
    let tester = try CommandTester(answers: [false])
    await tester.engine.setError(LowDiskSpace(freeBytes: 1), of: "db")
    await #expect(throws: ExitCode.failure) { try await tester.run("up", "--detach") }
    #expect(tester.askedQuestions == ["Download anyway?"])
  }

  @Test func unsupportedKeysAreListedAndNeedAYes() async throws {
    let compose = "services:\n  web:\n    image: nginx\n    privileged: true\n"
    let silent = try CommandTester(compose)
    await #expect(throws: ServiceFailure.self) { try await silent.run("up", "--detach") }
    #expect(silent.noteText.contains("web.privileged, line 4"))
    let declined = try CommandTester(compose, answers: [false])
    await #expect(throws: ExitCode.failure) { try await declined.run("up", "--detach") }
    #expect(await silent.engine.starts + declined.engine.starts == [])
    let accepted = try CommandTester(compose, answers: [true])
    try await accepted.run("up", "--detach")
    try await silent.run("up", "--detach", "--ignore-unsupported")
    #expect(await silent.engine.starts + accepted.engine.starts == ["web", "web"])
  }

  @Test func startsTheToolWhenItIsOff() async throws {
    let tester = try CommandTester()
    await tester.engine.setStatus(.stopped(isFirstStart: false))
    try await tester.run("up", "--detach")
    #expect(await tester.engine.serviceStarts == 1)
  }

  @Test func aToolThatCannotRunStopsBeforeAnythingStarts() async throws {
    let tester = try CommandTester()
    await tester.engine.setStatus(.tooOld(version: "0.9"))
    await #expect(throws: EngineError.tooOld(version: "0.9")) { try await tester.run("up") }
    #expect(await tester.engine.starts.isEmpty)
  }
}
