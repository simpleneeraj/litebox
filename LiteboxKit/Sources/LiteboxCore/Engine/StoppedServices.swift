import Foundation

struct StoppedServices {
  private let url: URL

  init(project: Project, support: URL) {
    url = support.appending(path: ProjectNames(project).network).appending(path: "stopped")
  }

  var names: Set<String> {
    let text = (try? String(contentsOf: url, encoding: .utf8)) ?? ""
    return Set(text.split(separator: "\n").map(String.init))
  }

  func add(_ services: Set<String>) throws {
    try write(names.union(services))
  }

  func remove(_ services: Set<String>) throws {
    guard !names.isDisjoint(with: services) else { return }
    try write(names.subtracting(services))
  }

  private func write(_ names: Set<String>) throws {
    try FileManager.default.createDirectory(
      at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
    try names.sorted().joined(separator: "\n").write(to: url, atomically: true, encoding: .utf8)
  }
}
