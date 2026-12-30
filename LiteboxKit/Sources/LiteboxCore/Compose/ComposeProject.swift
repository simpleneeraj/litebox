import Foundation
import Yams

public struct ComposeProject: Equatable, Sendable {
  public let project: Project
  public let unsupportedKeys: [UnsupportedKey]
  public let emptyVariables: [String]

  private static let fileNames = [
    "compose.yaml", "compose.yml", "docker-compose.yaml", "docker-compose.yml",
  ]

  public init(
    folder: URL, environment: [String: String] = ProcessInfo.processInfo.environment
  ) throws {
    let folder = URL(filePath: folder.resolvingSymlinksInPath().path, directoryHint: .isDirectory)
    let files = Self.fileNames.map { folder.appending(path: $0) }
    guard let file = files.first(where: { FileManager.default.fileExists(atPath: $0.path) }) else {
      throw ComposeError.noFile(folder: folder.path)
    }
    let defaults = EnvFile.values(in: folder.appending(path: ".env")) ?? [:]
    var variables = Variables(values: defaults.merging(environment) { $1 })
    let root = try variables.expand(Self.parse(String(contentsOf: file, encoding: .utf8)))
    var reader = ServiceReader(folder: folder, variables: variables.values)
    let services = try reader.services(in: root)

    var project = Project(
      name: try root.entries().first { $0.key == "name" }?.value.text ?? folder.lastPathComponent,
      folder: folder.path, servicesInStartOrder: try StartOrder.sorted(services))
    project.secretVariables = (Secrets.values(in: variables.values) + variables.secretDefaults).sorted()
    self.project = project
    unsupportedKeys = reader.unsupportedKeys.sorted { $0.line < $1.line }
    emptyVariables = variables.empty
  }

  public var unsupportedNames: Set<String> {
    Set(unsupportedKeys.map(\.name))
  }

  public func needsConsent(beyond accepted: Set<String>) -> Bool {
    !unsupportedNames.isSubset(of: accepted)
  }

  public static func read(_ folder: String) throws(ComposeError) -> ComposeProject {
    do {
      return try ComposeProject(folder: URL(filePath: folder, directoryHint: .isDirectory))
    } catch let error as ComposeError {
      throw error
    } catch {
      throw .unreadable(reason: error.localizedDescription)
    }
  }

  private static func parse(_ yaml: String) throws -> Node {
    do {
      guard let root = try Yams.compose(yaml: yaml) else {
        throw ComposeError.invalid(line: 1, reason: "The file is empty.")
      }
      return root
    } catch YamlError.scanner(_, let problem, let mark, _), YamlError.parser(_, let problem, let mark, _),
      YamlError.composer(_, let problem, let mark, _)
    {
      throw ComposeError.invalid(line: mark.line, reason: "\(problem).")
    } catch YamlError.duplicatedKeysInMapping(let keys, let context) {
      throw ComposeError.invalid(
        line: context.mark.line, reason: "\(keys.joined(separator: ", ")) appears twice.")
    }
  }
}
