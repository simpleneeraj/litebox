import Testing

@testable import LiteboxCore
@testable import LiteboxTestSupport

extension ProjectRunnerTests {
  @Test func aStartLoadsTheSavedPort() async {
    await engine.setSavedPorts("80:81", of: "web")
    await run([service("web")])
    #expect(await engine.startedPorts == [81])
    #expect(await log.services.last?.macPort == 81)
  }

  @Test func aNewChoiceWinsOverTheSavedPort() async {
    await engine.setSavedPorts("80:81", of: "web")
    var web = service("web")
    web.choose(.moved(to: 82), insteadOf: 80)
    await run([web])
    #expect(await engine.startedPorts == [82])
  }

  @Test func nothingStartsWhenSavedPortsCannotBeRead() async {
    await engine.setSavedPortsError(EngineError.notInstalled)
    await run([service("web")])
    #expect(await engine.starts.isEmpty)
    #expect(await log.services.last?.state.failure != nil)
  }
}
