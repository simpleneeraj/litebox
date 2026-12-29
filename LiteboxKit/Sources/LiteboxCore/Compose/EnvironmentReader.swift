import Foundation
import Yams

struct EnvironmentReader {
  let folder: URL
  let variables: [String: String]

  func values(in service: [String: Node]) throws -> [String: String] {
    let files = try service["env_file"].map(envFiles) ?? [:]
    return files.merging(try service["environment"].map(pairs) ?? [:]) { $1 }
  }

  private func envFiles(_ node: Node) throws -> [String: String] {
    let items = node.sequence.map(Array.init) ?? [node]
    return try items.reduce(into: [:]) { result, item in
      guard let path = item.text ?? item.mapping?["path"]?.text else {
        throw item.invalid("Expected a file name.")
      }
      let isRequired = item.mapping?["required"]?.text != "false"
      let values = EnvFile.values(in: URL(filePath: path, relativeTo: folder))
      guard values != nil || !isRequired else { throw ComposeError.missingEnvFile(path) }
      result.merge(values ?? [:]) { $1 }
    }
  }

  func pairs(_ node: Node) throws -> [String: String] {
    guard node.sequence == nil else { return try pairs(in: node.texts()) }
    let found = try node.entries().compactMap { entry in
      let value = entry.value.isNull ? variables[entry.key] : try entry.value.requiredText()
      return value.map { (entry.key, $0) }
    }
    return Dictionary(found) { $1 }
  }

  private func pairs(in lines: [String]) -> [String: String] {
    let found = lines.compactMap { line -> (String, String)? in
      let parts = line.split(separator: "=", maxSplits: 1, omittingEmptySubsequences: false).map(String.init)
      let value = parts.count == 2 ? parts[1] : variables[parts[0]]
      return value.map { (parts[0], $0) }
    }
    return Dictionary(found) { $1 }
  }
}
