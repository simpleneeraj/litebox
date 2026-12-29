import Yams

extension ServiceReader {
  mutating func build(_ node: Node, of service: String) throws -> BuildSettings {
    if let folder = node.text { return BuildSettings(folder: folder) }
    let entries = try node.entries()
    note(entries, notIn: ["context", "dockerfile", "target", "args"], under: "\(service).build")
    let values = Dictionary(entries.map { ($0.key, $0.value) }) { $1 }
    var build = BuildSettings(folder: values["context"]?.text ?? ".")
    build.dockerfile = values["dockerfile"]?.text
    build.target = values["target"]?.text
    build.arguments = try values["args"].map(environment.pairs) ?? [:]
    return build
  }
}
