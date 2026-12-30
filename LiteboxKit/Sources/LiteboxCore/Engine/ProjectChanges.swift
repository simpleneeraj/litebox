import Foundation

public struct ProjectChanges: Equatable, Sendable {
  private let names: Set<String>

  init(paths: [String]) {
    names = Set(paths.compactMap(Self.projectFile))
  }

  var isEmpty: Bool { names.isEmpty }

  public func concern(_ project: Project) -> Bool {
    let network = ProjectNames(project).network
    return names.contains { Self.belongs($0, to: network) }
  }

  public func concernOthers(than projects: [Project]) -> Bool {
    let networks = projects.map { ProjectNames($0).network }
    return names.contains { name in !networks.contains { Self.belongs(name, to: $0) } }
  }

  private static func projectFile(in path: String) -> String? {
    path.split(separator: "/").last { $0.hasPrefix(ProjectNames.prefix) }.map(String.init)
  }

  private static func belongs(_ name: String, to network: String) -> Bool {
    name == network || name.hasPrefix("\(network)-") || name.hasPrefix("\(network).")
  }
}
