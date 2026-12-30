import Foundation
import LiteboxCore

struct DownReport: Encodable {
  struct Volume: Encodable {
    let name: String
    let bytes: Int64?
  }

  let name: String
  let folder: String
  let stoppedServices: [String]
  let deletedVolumes: [Volume]

  init(project: Project, stopped: [String], removed: [ProjectVolume]) {
    name = project.name
    folder = project.folder
    stoppedServices = stopped
    deletedVolumes = removed.map { Volume(name: $0.name, bytes: $0.bytes) }
  }
}

extension ProjectVolume {
  var sizeText: String {
    bytes?.formatted(.byteCount(style: .file)) ?? "size unknown"
  }
}
