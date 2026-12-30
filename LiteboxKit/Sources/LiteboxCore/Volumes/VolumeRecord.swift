import Foundation

struct VolumeRecord: Decodable {
  struct Configuration: Decodable {
    let labels: [String: String]?
    let source: String?
  }

  let id: String
  let configuration: Configuration?

  func volume(of names: ProjectNames) -> ProjectVolume? {
    guard configuration?.labels?[ContainerLabel.project] == names.network else { return nil }
    let prefix = names.volume("")
    let name = id.hasPrefix(prefix) ? String(id.dropFirst(prefix.count)) : id
    return ProjectVolume(id: id, name: name, bytes: usedBytes)
  }

  private var usedBytes: Int64? {
    configuration?.source.flatMap { path in
      let values = try? URL(filePath: path).resourceValues(forKeys: [.totalFileAllocatedSizeKey])
      return values?.totalFileAllocatedSize.map(Int64.init)
    }
  }
}
