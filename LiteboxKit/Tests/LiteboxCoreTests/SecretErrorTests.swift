import Testing

@testable import LiteboxCore
@testable import LiteboxTestSupport

struct SecretErrorTests {
  @Test(arguments: ["hunter22", "ab&cdef99", "two words"])
  func aFailedStartHidesTheSecretsOfTheProject(_ password: String) async throws {
    let tool = try FakeTool(
      """
      "image inspect"*) fail 'image not found' ;;
      run*--detach*) fail 'bad value \(password) for DB_PASSWORD=\(password) end' ;;
      """)
    var settings = ServiceSettings()
    settings.environment = ["DB_PASSWORD": password]
    let app = Service(name: "app", kind: .api, source: .image("x"), port: nil, settings: settings)
    let error = await #expect(throws: EngineError.self) {
      try await tool.engine().start(
        app, in: Project(name: "shop", folder: "/shop", servicesInStartOrder: [app]))
    }
    #expect(error?.failureReason == "bad value •••• for DB_PASSWORD=•••• end")
  }

  @Test func anErrorOutsideAProjectHidesNamedSecrets() {
    let error = EngineError.commandFailed(command: "stop", reason: "API_KEY=abc end")
    #expect(error.failureReason == "API_KEY=•••• end")
  }
}
