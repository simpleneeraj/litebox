import Foundation
import Testing

@testable import LiteboxCore

struct ComposeProjectTests {
  private func read(
    _ yaml: String, files: [String: String] = [:], environment: [String: String] = [:]
  ) throws -> ComposeProject {
    let folder = URL.temporaryDirectory.appending(path: UUID().uuidString).appending(path: "shop")
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: folder.deletingLastPathComponent()) }
    for (name, text) in files.merging(["compose.yaml": yaml], uniquingKeysWith: { $1 }) {
      try text.write(to: folder.appending(path: name), atomically: true, encoding: .utf8)
    }
    return try ComposeProject(folder: folder, environment: environment)
  }

  @Test func aLinkToTheFolderIsTheSameProject() throws {
    let base = URL.temporaryDirectory.appending(path: UUID().uuidString)
    let (folder, link) = (base.appending(path: "shop"), base.appending(path: "link"))
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: base) }
    try "services: { web: { image: nginx } }".write(
      to: folder.appending(path: "compose.yaml"), atomically: true, encoding: .utf8)
    try FileManager.default.createSymbolicLink(at: link, withDestinationURL: folder)
    #expect(try ComposeProject(folder: link).project == ComposeProject(folder: folder).project)
  }

  @Test func readingAFolderExplainsWhatIsWrong() throws {
    let folder = URL.temporaryDirectory.appending(path: UUID().uuidString)
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: folder) }
    #expect(throws: ComposeError.noFile(folder: folder.path)) { try ComposeProject.read(folder.path) }
    try Data([0xFF, 0xFE, 0xFD]).write(to: folder.appending(path: "compose.yaml"))
    let error = #expect(throws: ComposeError.self) { try ComposeProject.read(folder.path) }
    #expect(error?.errorDescription == "The Compose file can’t be read")
  }

  @Test func readsATypicalProjectInStartOrder() throws {
    let found = try read(
      """
      services:
        web:
          build: ./web
          ports: ["3000:3000"]
          depends_on:
            api: { condition: service_healthy }
        api:
          build: { context: ./api, dockerfile: Dockerfile.dev, target: dev, args: { NODE: 22 } }
          command: npm run "start dev"
          ports: ["8080:80"]
          volumes: ["./api:/app", "/app/node_modules", "cache:/cache:ro"]
          depends_on: [db]
          restart: unless-stopped
        db:
          image: postgres:17
          environment:
            - POSTGRES_PASSWORD=a=b
          healthcheck:
            test: ["CMD-SHELL", "pg_isready"]
            interval: 1m30s
            retries: 5
      volumes:
        cache:
      """)
    let project = found.project
    #expect(found.unsupportedKeys.isEmpty)
    #expect(project.name == "shop")
    #expect(project.services.map(\.name) == ["db", "api", "web"])

    let db = try #require(project.service("db"))
    #expect(db.kind == .database)
    #expect(db.macPort == nil)
    #expect(db.addressFromServices == "postgres://db:5432")
    #expect(db.settings.environment == ["POSTGRES_PASSWORD": "a=b"])
    #expect(db.settings.healthCheck?.command == ["/bin/sh", "-c", "pg_isready"])
    #expect(db.settings.healthCheck?.interval == .seconds(90))
    #expect(db.settings.healthCheck?.retries == 5)

    let api = try #require(project.service("api"))
    #expect(api.macPort == 8080)
    #expect(api.containerPort == 80)
    #expect(api.settings.command == ["npm", "run", "start dev"])
    #expect(api.settings.restart == .always)
    #expect(api.settings.volumes.map(\.path) == ["/app", "/app/node_modules", "/cache"])
    #expect(api.settings.volumes[0].source == .folder("\(project.folder)/api"))
    #expect(
      api.settings.volumes[2] == VolumeMount(source: .volume("cache"), path: "/cache", isReadOnly: true))
    guard case .build(let build) = api.source else {
      Issue.record("api should be built")
      return
    }
    #expect(build.arguments == ["NODE": "22"])
    #expect(build.dockerfile == "Dockerfile.dev")
    #expect(project.website?.name == "web")
  }

  @Test func listsUnsupportedKeysWithTheirLines() throws {
    let found = try read(
      """
      x-shared: 1
      services:
        web:
          image: nginx
          privileged: true
          build:
            context: .
            ssh: default
          depends_on:
            job: { condition: service_completed_successfully }
        job:
          image: alpine
      networks:
        front:
      """)
    #expect(
      found.unsupportedKeys == [
        UnsupportedKey(name: "web.privileged", line: 5),
        UnsupportedKey(name: "web.build.ssh", line: 8),
        UnsupportedKey(name: "web.depends_on.job.condition", line: 10),
        UnsupportedKey(name: "networks", line: 13),
      ])
  }

  @Test func namesTheServicesInACircle() {
    #expect(throws: ComposeError.circular(["a", "b", "c", "a"])) {
      try read(
        """
        services:
          a: { image: x, depends_on: [b] }
          b: { image: x, depends_on: [c] }
          c: { image: x, depends_on: [a] }
        """)
    }
  }

  @Test func fillsInVariables() throws {
    let found = try read(
      """
      services:
        web:
          image: "nginx:${TAG:-alpine}"
          ports: ["${PORT}:80"]
          environment:
            FROM_FILE: $FROM_FILE
            FROM_MAC: ${FROM_MAC}
            NESTED: ${NO:-${TAG:-deep}}
            PRICE: $$5
            GONE: ${GONE}
            INHERITED:
      """, files: [".env": "PORT=8088\nFROM_FILE='a b' \nFROM_MAC=file\n# note\nINHERITED=yes # why"],
      environment: ["FROM_MAC": "mac"])
    let web = try #require(found.project.service("web"))
    #expect(web.source == .image("nginx:alpine"))
    #expect(web.macPort == 8088)
    #expect(
      web.settings.environment == [
        "FROM_FILE": "a b", "FROM_MAC": "mac", "NESTED": "deep", "PRICE": "$5", "GONE": "",
        "INHERITED": "yes",
      ])
    #expect(found.emptyVariables == ["GONE"])
  }

  @Test func aRequiredVariableStopsWithItsMessage() {
    #expect(throws: ComposeError.missingVariable(name: "KEY", message: "add your key")) {
      try read("services: { a: { image: \"${KEY:?add your key}\" } }")
    }
  }

  @Test func mergesSharedSettings() throws {
    let found = try read(
      """
      x-base: &base
        image: redis:7
        environment: { A: "1" }
      services:
        one:
          <<: *base
        two:
          <<: *base
          environment: { B: "2" }
      """)
    #expect(found.project.service("one")?.settings.environment == ["A": "1"])
    #expect(found.project.service("two")?.settings.environment == ["B": "2"])
    #expect(found.project.service("two")?.kind == .cache)
  }

  @Test func environmentWinsOverEnvFiles() throws {
    let found = try read(
      """
      services:
        a:
          image: x
          env_file: [a.env, { path: gone.env, required: false }]
          environment: { SAME: here }
      """, files: ["a.env": "SAME=file\nexport OTHER=\"two words\""])
    #expect(found.project.service("a")?.settings.environment == ["SAME": "here", "OTHER": "two words"])
    #expect(throws: ComposeError.missingEnvFile("gone.env")) {
      try read("services: { a: { image: x, env_file: gone.env } }")
    }
  }

  @Test(arguments: [
    ("\"80\"", [PortMapping(mac: 80, container: 80)]),
    ("\"127.0.0.1:81:80\"", [PortMapping(mac: 81, container: 80)]),
    ("\"53:53/udp\"", [PortMapping(mac: 53, container: 53, isUDP: true)]),
    ("\"90-91:80-81\"", [PortMapping(mac: 90, container: 80), PortMapping(mac: 91, container: 81)]),
    ("{ target: 80, published: \"8080\" }", [PortMapping(mac: 8080, container: 80)]),
  ])
  func readsPorts(text: String, expected: [PortMapping]) throws {
    let service = try #require(
      read("services: { a: { image: x, ports: [\(text)] } }").project.services.first)
    #expect(service.publishedPorts == expected)
  }

  @Test(arguments: [
    ("services:\n  a:\n    ports: [\"80\"]\n", 2),
    ("services:\n  a:\n    image: x\n    ports: [\"eighty\"]\n", 4),
    ("services:\n  a:\n    image: x\n    ports: [{ target: 80, published: \"80-90\" }]\n", 4),
    ("services:\n  a:\n    image: x\n    depends_on: [b]\n", 2),
    ("services:\n  a:\n    image: x\n    restart: maybe\n", 4),
    ("services:\n  a:\n    image: x\n    platform: linux/arm/v7\n", 4),
    ("name: x\n", 1),
    ("services:\n  a: [\n", 3),
  ])
  func saysWhichLineIsWrong(yaml: String, line: Int) throws {
    let error = #expect(throws: ComposeError.self) { try read(yaml) }
    guard case .invalid(let found, let reason) = error else {
      Issue.record("Unexpected error: \(String(describing: error))")
      return
    }
    #expect(found == line)
    #expect(!reason.isEmpty)
  }

  @Test func aFolderWithoutAFileSaysSo() {
    #expect(throws: ComposeError.noFile(folder: "/nowhere")) {
      try ComposeProject(folder: URL(filePath: "/nowhere"), environment: [:])
    }
  }
}
