import Foundation
import Yams

struct VolumeReader {
  let folder: URL
  let service: String

  func volume(in node: Node) throws -> VolumeMount {
    if let mapping = node.mapping { return try longForm(mapping, node: node) }
    let text = try node.requiredText()
    let parts = text.split(separator: ":").map(String.init)
    guard let first = parts.first, parts.count <= 3 else {
      throw node.invalid("“\(text)” is not a volume.")
    }
    guard parts.count > 1 else { return unnamed(path: first) }
    let isReadOnly = parts.count == 3 && parts[2].split(separator: ",").contains("ro")
    return VolumeMount(source: source(first), path: parts[1], isReadOnly: isReadOnly)
  }

  private func longForm(_ mapping: Node.Mapping, node: Node) throws -> VolumeMount {
    guard let path = mapping["target"]?.text else { throw node.invalid("This volume has no target.") }
    let isReadOnly = mapping["read_only"]?.text == "true"
    guard let name = mapping["source"]?.text else { return unnamed(path: path) }
    switch mapping["type"]?.text {
    case "bind": return VolumeMount(source: .folder(absolute(name)), path: path, isReadOnly: isReadOnly)
    case "volume": return VolumeMount(source: .volume(name), path: path, isReadOnly: isReadOnly)
    default: throw node.invalid("Only bind and volume mounts work.")
    }
  }

  private func unnamed(path: String) -> VolumeMount {
    VolumeMount(source: .volume("\(service)-\(StableHash.text(of: path))"), path: path)
  }

  private func source(_ text: String) -> VolumeMount.Source {
    let isFolder = text.hasPrefix(".") || text.hasPrefix("/") || text.hasPrefix("~")
    return isFolder ? .folder(absolute(text)) : .volume(text)
  }

  private func absolute(_ path: String) -> String {
    let expanded = NSString(string: path).expandingTildeInPath
    return URL(filePath: expanded, relativeTo: folder).standardizedFileURL.path
  }
}
