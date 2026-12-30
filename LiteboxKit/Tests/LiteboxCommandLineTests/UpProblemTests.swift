import ArgumentParser
import Testing

@testable import LiteboxCommandLine
@testable import LiteboxCore
@testable import LiteboxTestSupport

@Suite(.timeLimit(.minutes(1)))
struct UpProblemTests {
  @Test func aPartlyFailedStartSaysWhatStillRuns() async throws {
    let tester = try CommandTester()
    await tester.engine.setError(EngineError.notAnswering, of: "web")
    await tester.engine.setRunning(["db"])
    await #expect(throws: ExitCode.failure) { try await tester.run("up", "--detach") }
    #expect(tester.noteText.contains("Still running: db."))
    #expect(tester.noteText.hasSuffix("Run litebox down to stop them."))
  }

  @Test func aStartThatLeavesNothingBehindDoesNotMentionIt() async throws {
    let tester = try CommandTester()
    await tester.engine.setError(EngineError.notAnswering, of: "db")
    await #expect(throws: ExitCode.failure) { try await tester.run("up", "--detach") }
    #expect(!tester.noteText.contains("Still running"))
  }

  @Test func aServiceThatNeverGetsReadyIsNotCalledStopped() async throws {
    let tester = try CommandTester()
    await tester.engine.setConditions([.stopped(exitCode: 1)], of: "db")
    await tester.engine.setRunning(["db"])
    await #expect(throws: ExitCode.failure) { try await tester.run("up") }
    #expect(!tester.noteText.contains("is running any more"))
    #expect(tester.noteText.contains("Still running: db."))
  }

  @Test func aVariableWithoutAValueIsNamed() async throws {
    let compose = "services: { db: { image: postgres, environment: { PASSWORD: \"${DB_PASS%@}\" } } }"
    let forgotten = try CommandTester(compose.replacing("%@", with: ""))
    try await forgotten.run("up", "--detach")
    #expect(forgotten.noteText.contains("left empty: DB_PASS. Add them to the .env file"))
    let withDefault = try CommandTester(compose.replacing("%@", with: ":-tomato-42"))
    try await withDefault.run("up", "--detach")
    #expect(!withDefault.noteText.contains("left empty"))
  }

  @Test func aFullDiskNamesTheFlag() async throws {
    let tester = try CommandTester()
    await tester.engine.setError(LowDiskSpace(freeBytes: 1), of: "db")
    await #expect(throws: ExitCode.failure) { try await tester.run("up", "--detach") }
    #expect(tester.noteText.contains("litebox up --download-anyway"))
  }
}
