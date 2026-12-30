import Foundation
import Testing

@testable import LiteboxCore
@testable import LiteboxTestSupport

private actor PhaseLog {
  private(set) var phases: [EnginePhase] = []
  func add(_ phase: EnginePhase) { phases.append(phase) }
}

struct EngineSetupTests {
  private let engine = FakeEngine()
  private let log = PhaseLog()

  private func prepare() async -> [EnginePhase] {
    await EngineSetup(engine: engine).prepare { await log.add($0) }
    return await log.phases
  }

  @Test func aRunningToolIsReadyWithoutAStart() async {
    #expect(await prepare() == [.ready])
    #expect(await engine.serviceStarts == 0)
  }

  @Test func aStoppedToolIsStarted() async {
    await engine.setStatus(.stopped(isFirstStart: true))
    #expect(await prepare() == [.starting(isFirstStart: true), .ready])
  }

  @Test func aToolThatDoesNotAnswerIsStarted() async {
    await engine.setStatus(.unanswered(isFirstStart: false))
    #expect(await prepare() == [.starting(isFirstStart: false), .ready])
  }

  @Test func aFailedStartSaysWhy() async {
    await engine.setStatus(.stopped(isFirstStart: false))
    await engine.setStartError(EngineError.startTimedOut(.seconds(30)))
    #expect(await prepare().last == .failed(reason: "It didn’t answer within 30 seconds."))
  }

  @Test(arguments: [
    (EngineStatus.missing, EnginePhase.missing), (.tooOld(version: "0.9"), .tooOld(version: "0.9")),
  ])
  func aMissingOrOldToolIsNeverStarted(status: EngineStatus, phase: EnginePhase) async {
    await engine.setStatus(status)
    #expect(await prepare() == [phase])
    #expect(await engine.serviceStarts == 0)
  }

  @Test func checkingNeverStartsTheTool() async {
    await engine.setStatus(.stopped(isFirstStart: false))
    await EngineSetup(engine: engine).check { await log.add($0) }
    #expect(await log.phases.isEmpty)
    #expect(await engine.serviceStarts == 0)
  }

  @Test func comingBackNeverStartsAToolThatWasTurnedOff() {
    let checked: [EnginePhase] = [.ready, .missing, .tooOld(version: "0.9")]
    let left: [EnginePhase] = [.checking, .starting(isFirstStart: false), .stopped, .failed(reason: "busy")]
    #expect(checked.allSatisfy { $0.isCheckedOnReturn })
    #expect(!left.contains { $0.isCheckedOnReturn })
  }

  @Test func nothingStartsWhileTheToolIsNotReady() {
    var shop = Project(
      name: "shop", folder: "/shop",
      servicesInStartOrder: [Service(name: "api", kind: .api, source: .image("x"), port: 80)])
    #expect(EnginePhase.ready.allowsStart(of: shop))
    #expect(!EnginePhase.missing.allowsStart(of: shop))
    #expect(!EnginePhase.stopped.allowsStart(of: shop))
    shop.queueServices()
    #expect(!EnginePhase.ready.allowsStart(of: shop))
  }

  @Test(arguments: [EngineError.notInstalled, .tooOld(version: "0.9")])
  func theNextStepNamesTheInstaller(error: EngineError) {
    #expect(error.recoverySuggestion?.contains(EngineRequirement.installerAddress) == true)
  }

  @Test(arguments: [
    ("0.9.0", false), ("0.12.3", false), ("1.0", true), ("1.0.0", true), ("1.8.0", true), ("2.1", true),
  ])
  func acceptsVersionOneAndLater(version: String, isAccepted: Bool) {
    #expect(EngineRequirement.accepts(version) == isAccepted)
    #expect(EngineRequirement.version(in: "container CLI version \(version) (build: release)") == version)
  }
}
