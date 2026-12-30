import ArgumentParser
import Testing

@testable import LiteboxCommandLine
@testable import LiteboxCore
@testable import LiteboxTestSupport

struct DownCommandTests {
  private let data = ProjectVolume(id: "x-data", name: "data", bytes: 2_000_000)

  private func tester(answers: [Bool] = []) async throws -> CommandTester {
    let tester = try CommandTester(answers: answers)
    await tester.engine.setRunning(["web", "db"])
    await tester.engine.setVolumes([data])
    return tester
  }

  @Test func stopsAndKeepsVolumes() async throws {
    let tester = try await tester()
    try await tester.run("down")
    #expect(await tester.engine.stops == [["db", "web"]])
    #expect(await tester.engine.removedVolumes.isEmpty)
    #expect(tester.noteText == "Stopped db, web.\nIts data is kept.")
    #expect(tester.output.isEmpty)
  }

  @Test func showsNamesAndSizesBeforeDeletingVolumes() async throws {
    let tester = try await tester(answers: [true])
    try await tester.run("down", "--volumes")
    #expect(tester.noteText.contains("data, 2 MB"))
    #expect(await tester.engine.removedVolumes == [data])
  }

  @Test func aNoChangesNothing() async throws {
    let tester = try await tester(answers: [false])
    await #expect(throws: ExitCode.failure) { try await tester.run("down", "--volumes") }
    #expect(await tester.engine.removedVolumes.isEmpty)
    #expect(await tester.engine.stops.isEmpty)
  }

  @Test func withoutATerminalOnlyTheFlagDeletesVolumes() async throws {
    let tester = try await tester()
    await #expect(throws: ServiceFailure.self) { try await tester.run("down", "--volumes") }
    #expect(await tester.engine.stops.isEmpty)
    try await tester.run("down", "--volumes", "--yes", "--json")
    #expect(tester.askedQuestions.count == 1)
    let volumes = try #require(try tester.json()["deletedVolumes"] as? [[String: Any]])
    #expect(volumes.first?["name"] as? String == "data")
    #expect(try tester.json()["stoppedServices"] as? [String] == ["db", "web"])
  }

  @Test func alsoStopsAServiceThatLeftTheComposeFile() async throws {
    let tester = try await tester()
    await tester.engine.setRunning(["db", "site"])
    try await tester.run("down")
    #expect(await tester.engine.stops == [["db", "web", "site"]])
    #expect(tester.noteText.hasPrefix("Stopped db, site."))
  }

  @Test(arguments: ["down", "ps"])
  func aToolThatDoesNotAnswerIsNotTakenForOff(command: String) async throws {
    let tester = try await tester()
    await tester.engine.setStatus(.unanswered(isFirstStart: false))
    await #expect(throws: EngineError.notAnswering) { try await tester.run(command) }
    #expect((tester.output + tester.noteText).isEmpty)
  }

  @Test(arguments: ["down", "ps"])
  func anInterruptedCheckReportsNothing(command: String) async throws {
    let tester = try await tester()
    await tester.engine.setStatus(.stopped(isFirstStart: false))
    let work = Task {
      withUnsafeCurrentTask { $0?.cancel() }
      try await tester.run(command)
    }
    await #expect(throws: CancellationError.self) { try await work.value }
    #expect((tester.output + tester.noteText).isEmpty)
  }

  @Test func neverStartsTheTool() async throws {
    let tester = try await tester()
    await tester.engine.setStatus(.stopped(isFirstStart: false))
    try await tester.run("down")
    await #expect(throws: EngineError.turnedOff) { try await tester.run("down", "--volumes") }
    #expect(await tester.engine.serviceStarts == 0)
    #expect(await tester.engine.stops.isEmpty)
  }
}
