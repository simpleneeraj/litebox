import Foundation
import Testing

@testable import LiteboxCore
@testable import LiteboxTestSupport

struct DoctorTests {
  private let engine = FakeEngine()

  private func checks(macOS: (Int, Int) = (27, 3), isAppleSilicon: Bool = true) async -> [DoctorCheck] {
    let version = OperatingSystemVersion(majorVersion: macOS.0, minorVersion: macOS.1, patchVersion: 0)
    return await Doctor(engine: engine, mac: Mac(version: version, isAppleSilicon: isAppleSilicon)).checks()
  }

  @Test func aHealthyMacPassesEverything() async {
    #expect(await checks().map(\.result) == Array(repeating: .passed, count: 5))
  }

  @Test func everyProblemHasANextStep() async {
    await engine.setStatus(.tooOld(version: "0.9"))
    let checks = await checks(macOS: (15, 6), isAppleSilicon: false)
    #expect(checks.map(\.result) == [.failed, .failed, .failed, .notChecked, .notChecked])
    #expect(checks.allSatisfy { $0.reason != nil && $0.nextStep != nil })
  }

  @Test func onlyLooksWhenTheToolIsOff() async {
    await engine.setStatus(.stopped(isFirstStart: false))
    #expect(await checks().map(\.result) == [.passed, .passed, .passed, .failed, .notChecked])
    #expect(await engine.serviceStarts == 0)
    #expect(await engine.nameChecks == 0)
  }

  @Test func saysWhenTheToolDoesNotAnswer() async {
    await engine.setStatus(.unanswered(isFirstStart: false))
    #expect(await checks()[3].title == "Apple’s container tool didn’t answer")
  }

  @Test func neverRisksRunningContainersOnAnAffectedMacOS() async {
    await engine.setRunning(["web"])
    let affected = await checks(macOS: (27, 2))
    #expect(affected.first?.result == .warning)
    #expect(affected.last?.result == .notChecked)
    #expect(affected.last?.nextStep?.contains("container builder stop") == true)
    #expect(await engine.nameChecks == 0)
    #expect(await checks().last?.result == .passed)
  }

  @Test func saysWhyNamesDoNotWork() async {
    await engine.setNameError(EngineError.namesDoNotWork)
    #expect(await checks().last?.title == "Services can’t reach each other by name")
  }

  @Test func aSecondTestServiceThatCannotStartSaysWhy() async throws {
    let tool = try FakeTool(
      """
      "list "*) echo '[{"id":"s","configuration":{"labels":{"litebox.service":"server"}},"status":{"state":"running"}}]' ;;
      "image inspect"*|"stats "*) echo "[]" ;;
      "exec "*) echo "0: 00000000:1F90 00000000:0000 0A" ;;
      "run "*client*) fail "no memory left" ;;
      """)
    let failure = await #expect(throws: ServiceFailure.self) { try await tool.engine().checkServiceNames() }
    #expect(failure?.lastLines == ["no memory left"])
  }

  @Test(arguments: [true, false])
  func theNameTestRemovesOnlyWhatItMade(hadImage: Bool) async throws {
    let tool = try FakeTool(
      """
      "image inspect"*) \(hadImage ? "echo '[]'" : #"grep -q "image pull" "$(dirname "$0")/calls" || fail missing"#) ;;
      "run "*) fail "no luck" ;;
      """)
    await #expect(throws: ServiceFailure.self) { try await tool.engine().checkServiceNames() }
    #expect(tool.calls(startingWith: "run").count == 1)
    #expect(!tool.calls(startingWith: "run").contains { $0.contains(ContainerLabel.folder) })
    #expect(tool.calls(startingWith: "image delete").count == (hadImage ? 0 : 1))
  }
}
