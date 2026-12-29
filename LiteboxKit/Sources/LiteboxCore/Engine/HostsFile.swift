import Foundation

struct HostsFile {
  let url: URL
  private let hostnames: [String]

  init(project: Project, names: ProjectNames, support: URL) {
    url = support.appending(path: names.network).appending(path: "hosts")
    hostnames = project.services.map { names.container(for: $0.id) }
  }

  func text(for containers: [ServiceContainer]) -> String {
    let services = containers.compactMap { container in
      container.address.map { "\($0) \(container.service)" }
    }
    let lines = ["127.0.0.1 localhost", "::1 localhost"] + hostnames.map { "127.0.1.1 \($0)" } + services
    return lines.joined(separator: "\n") + "\n"
  }

  func write(_ containers: [ServiceContainer]) throws {
    let text = text(for: containers)
    guard text != (try? String(contentsOf: url, encoding: .utf8)) else { return }
    try FileManager.default.createDirectory(
      at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
    try text.write(to: url, atomically: false, encoding: .utf8)
  }

  func remove() throws {
    guard FileManager.default.fileExists(atPath: url.path) else { return }
    try FileManager.default.removeItem(at: url.deletingLastPathComponent())
  }
}
