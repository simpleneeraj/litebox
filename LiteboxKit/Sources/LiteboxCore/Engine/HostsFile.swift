import Foundation

struct HostsFile {
  private static let longestAddress = 15

  let url: URL
  private let hostnames: [String]
  private let services: [String]

  init(project: Project, names: ProjectNames, support: URL) {
    url = support.appending(path: names.network).appending(path: "hosts")
    hostnames = project.services.map { names.container(for: $0.id) }
    services = project.services.map(\.name)
  }

  func text(for containers: [ServiceContainer]) -> String {
    let others = containers.map(\.service).filter { !services.contains($0) }
    let names = (services + others).map { name in
      line(for: name, address: containers.first { $0.service == name }?.address)
    }
    let lines = ["127.0.0.1 localhost", "::1 localhost"] + hostnames.map { "127.0.1.1 \($0)" } + names
    return lines.joined(separator: "\n") + "\n"
  }

  func write(_ containers: [ServiceContainer]) throws {
    let text = text(for: containers)
    guard text != (try? String(contentsOf: url, encoding: .utf8)) else { return }
    try FileManager.default.createDirectory(
      at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
    guard FileManager.default.fileExists(atPath: url.path) else {
      return try text.write(to: url, atomically: false, encoding: .utf8)
    }
    let file = try FileHandle(forWritingTo: url)
    try file.write(contentsOf: Data(text.utf8))
    try file.truncate(atOffset: UInt64(text.utf8.count))
    try file.close()
  }

  private func line(for name: String, address: String?) -> String {
    (address ?? "#").padding(toLength: Self.longestAddress, withPad: " ", startingAt: 0) + " " + name
  }

  func remove() throws {
    guard FileManager.default.fileExists(atPath: url.path) else { return }
    try FileManager.default.removeItem(at: url.deletingLastPathComponent())
  }
}
