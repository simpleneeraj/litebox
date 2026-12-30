import Foundation
import Testing

@testable import LiteboxCore
@testable import LiteboxTestSupport

struct SecretsTests {
  private func secrets(_ environment: [String: String]) -> Secrets {
    var settings = ServiceSettings()
    settings.environment = environment
    let api = Service(name: "api", kind: .api, source: .image("x"), port: nil, settings: settings)
    return Secrets(Project(name: "shop", folder: "/shop", servicesInStartOrder: [api]))
  }

  @Test(arguments: [
    "API_KEY", "GITHUB_TOKEN", "CLIENT_SECRET", "DB_PASSWORD", "apiKey", "access-token", "Secret_Value",
    "password", "MY_TOKEN_2", "secrets.key",
  ])
  func hidesTheValueOfEachName(_ name: String) {
    let secrets = Secrets()
    #expect(secrets.hide(in: "start \(name)=a1!b,c end") == "start \(name)=•••• end")
    #expect(secrets.hide(in: "\(name): a1b2") == "\(name): ••••")
    #expect(secrets.hide(in: "\(name)='two words' x") == "\(name)='••••' x")
    #expect(secrets.hide(in: #"{"\#(name)" : "a\"b c","port":80}"#) == #"{"\#(name)" : "••••","port":80}"#)
    #expect(secrets.hide(in: #"{\"\#(name)\":\"a b\",\"n\":1}"#) == #"{\"\#(name)\":\"••••\",\"n\":1}"#)
  }

  @Test(arguments: [
    ("GET /?token=abc&page=2", "GET /?token=••••&page=2"),
    ("token: Bearer abc.def", "token: ••••"),
    ("\u{1B}[36mpassword\u{1B}[0m=abc\u{1B}[0m ok", "\u{1B}[36mpassword\u{1B}[0m=••••\u{1B}[0m ok"),
    (#""password"=>"abc""#, #""password"=>"••••""#),
    ("password:abc", "password:••••"),
  ])
  func hidesValuesInOtherShapes(_ line: String, _ hidden: String) {
    #expect(Secrets().hide(in: line) == hidden)
  }

  @Test(arguments: [
    "password authentication failed for user postgres", "listening on http://keycloak:8080/realms",
    "PORT=8080 USER=anna", #"{"hasPassword":true,"keys":["a"]}"#,
    "KeyError: 'DATABASE_URL'", "TokenExpiredError: jwt expired", "JsonWebTokenError: invalid signature",
    "java.security.InvalidKeyException: Wrong size",
  ])
  func leavesOtherTextAlone(_ line: String) {
    #expect(Secrets().hide(in: line) == line)
  }

  @Test func hidesASecretInsideAnErrorMessage() {
    #expect(Secrets().hide(in: "KeyError: token=abc") == "KeyError: token=••••")
  }

  @Test func hidesABareValueOfTheProject() {
    let secrets = secrets(["DB_PASSWORD": "p@ss/w\"rd", "API_KEY": "abcd", "USER": "anna"])
    #expect(secrets.hide(in: "anna used p@ss/w\"rd and abcd") == "anna used •••• and ••••")
    #expect(secrets.hide(in: "postgres://anna:p%40ss%2Fw%22rd@db") == "postgres://anna:••••@db")
    #expect(secrets.hide(in: #"{"text":"p@ss\/w\"rd"}"#) == #"{"text":"••••"}"#)
  }

  @Test func hidesLongerValuesFirstAndEveryLineOfAKey() {
    let secrets = secrets(["A_KEY": "abcd", "B_KEY": "abcd-efgh", "TLS_KEY": "-----BEGIN\nMIIEow\n-----END"])
    #expect(secrets.hide(in: "abcd-efgh abcd") == "•••• ••••")
    #expect(secrets.hide(in: "MIIEow") == "••••")
  }

  @Test func aValueWithSpacesIsHiddenWhole() {
    #expect(secrets(["PASSWORD": "two words"]).hide(in: "PASSWORD=two words.") == "PASSWORD=••••.")
    #expect(secrets(["PASSWORD": "password"]).hide(in: "PASSWORD=other") == "PASSWORD=••••")
  }

  @Test func commonShortValuesStayReadable() {
    let secrets = secrets(["USE_KEY": "true", "KEY_COUNT": "3600", "KEY": "x"])
    #expect(secrets.hide(in: "true after 3600 x") == "true after 3600 x")
  }

  @Test func knowsValuesTheComposeFileOnlyMentions() throws {
    let folder = URL.temporaryDirectory.appending(path: UUID().uuidString)
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: folder) }
    try "DB_PASSWORD=hunter22".write(
      to: folder.appending(path: ".env"), atomically: true, encoding: .utf8)
    try """
    services:
      api:
        build: { context: ., args: { NPM_TOKEN: npm-1234 } }
        environment: { DATABASE_URL: "postgres://u:${DB_PASSWORD}@db/${API_KEY:-fallback9}" }
    """.write(to: folder.appending(path: "compose.yaml"), atomically: true, encoding: .utf8)
    let project = try ComposeProject(folder: folder, environment: [:]).project
    let hidden = Secrets(project).hide(in: "postgres://u:hunter22@db/fallback9 npm-1234")
    #expect(hidden == "postgres://u:••••@db/•••• ••••")
  }

  @Test func logsAndLastLinesNeverShowASecret() async throws {
    let tool = try FakeTool(#"logs*) echo "PASSWORD=x"; printf "got hunter22" ;;"#)
    var settings = ServiceSettings()
    settings.environment = ["API_TOKEN": "hunter22"]
    let api = Service(name: "api", kind: .api, source: .image("x"), port: nil, settings: settings)
    let project = Project(name: "shop", folder: "/shop", servicesInStartOrder: [api])
    let engine = tool.engine()
    let expected = ["PASSWORD=••••", "got ••••"]
    #expect(try await engine.lastLines(20, of: api, in: project) == expected)
    #expect(await engine.logs(of: api, in: project).reduce(into: []) { $0.append($1) } == expected)
  }

  @Test func aLongLineIsQuick() {
    let line = String(repeating: "keytokena-b.", count: 4000)
    #expect(ContinuousClock().measure { _ = Secrets().hide(in: line) } < .seconds(2))
  }
}
