import Foundation
import Testing

@testable import LiteboxCore

struct HostsFileTests {
  private let project = Project(
    name: "Shop", folder: "/code/shop",
    servicesInStartOrder: ["db", "web"].map {
      Service(name: $0, kind: .api, source: .image("nginx"), port: nil)
    })

  private func hosts(in support: URL = URL(filePath: "/support")) -> HostsFile {
    HostsFile(project: project, names: ProjectNames(project), support: support)
  }

  private func container(_ service: String, address: String?) -> ServiceContainer {
    ServiceContainer(
      id: service, service: service, isRunning: address != nil, address: address, startDate: nil,
      folder: nil, configHash: nil)
  }

  private func addresses(in text: String) -> [String: String] {
    let words = text.split(separator: "\n").map { $0.split(separator: " ").map(String.init) }
    return Dictionary(words.filter { $0[0] != "#" }.map { ($0[1], $0[0]) }) { first, _ in first }
  }

  @Test func onlyServicesWithAnAddressAreFound() {
    let text = hosts().text(for: [container("web", address: nil), container("db", address: "10.0.0.2")])
    let found = addresses(in: text)
    #expect(found["db"] == "10.0.0.2")
    #expect(found["web"] == nil)
    #expect(found[ProjectNames(project).container(for: "db")] == "127.0.1.1")
  }

  @Test func aServiceNoLongerInTheComposeFileIsStillFound() {
    let text = hosts().text(for: [container("cache", address: "10.0.0.9")])
    #expect(addresses(in: text)["cache"] == "10.0.0.9")
  }

  @Test func aStartingServiceNeverMovesTheOthers() throws {
    let before = hosts().text(for: [container("db", address: "192.168.67.8")])
    let after = hosts().text(for: [
      container("web", address: "192.168.167.130"), container("db", address: "192.168.67.8"),
    ])
    #expect(before.utf8.count == after.utf8.count)
    let line = "192.168.67.8    db"
    #expect(try #require(before.range(of: line)) == #require(after.range(of: line)))
  }

  @Test func theFileIsChangedInPlace() throws {
    let support = URL.temporaryDirectory.appending(path: UUID().uuidString)
    defer { try? FileManager.default.removeItem(at: support) }
    let file = hosts(in: support)
    try file.write([container("db", address: "10.0.0.2"), container("cache", address: "10.0.0.9")])
    let number = try fileNumber(of: file.url)
    try file.write([container("db", address: "10.0.0.3")])
    #expect(
      try String(contentsOf: file.url, encoding: .utf8).hasSuffix("10.0.0.3        db\n#               web\n")
    )
    #expect(try fileNumber(of: file.url) == number)
  }

  private func fileNumber(of url: URL) throws -> Int {
    try #require(FileManager.default.attributesOfItem(atPath: url.path)[.systemFileNumber] as? Int)
  }
}
