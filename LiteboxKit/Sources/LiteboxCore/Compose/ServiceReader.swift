import Foundation
import Yams

struct ServiceReader {
  let folder: URL
  let variables: [String: String]
  private(set) var unsupportedKeys: [UnsupportedKey] = []

  private static let serviceKeys: Set<String> = [
    "image", "build", "command", "ports", "environment", "env_file", "volumes", "depends_on",
    "healthcheck", "restart",
  ]

  init(folder: URL, variables: [String: String]) {
    self.folder = folder
    self.variables = variables
  }

  mutating func services(in root: Node) throws -> [Service] {
    let entries = try root.entries()
    note(entries, notIn: ["name", "version", "services", "volumes"])
    guard let list = entries.first(where: { $0.key == "services" }) else {
      throw root.invalid("The file has no services.")
    }
    let services = try list.value.entries().map { try service($0) }
    guard !services.isEmpty else {
      throw ComposeError.invalid(line: list.line, reason: "There are no services.")
    }
    let volumes = try entries.first { $0.key == "volumes" }?.value.entries() ?? []
    for volume in volumes {
      note(try volume.value.entries(), notIn: [], under: "volumes.\(volume.key)")
    }
    try checkDependencies(of: services, in: list.value)
    return services
  }

  private mutating func service(_ entry: Node.Entry) throws -> Service {
    let entries = try entry.value.entries()
    note(entries, notIn: Self.serviceKeys, under: entry.key)
    let values = Dictionary(entries.map { ($0.key, $0.value) }) { $1 }
    let source = try source(of: entry, values: values)
    let ports = try values["ports"]?.items().flatMap(PortReader.ports) ?? []
    let mainPort = ports.first { !$0.isUDP }
    let known = KnownImage.matching(service: entry.key, source: source)
    var service = Service(
      name: entry.key, kind: known.kind, source: source, port: mainPort?.container ?? known.port,
      settings: try settings(of: entry.key, values: values, morePorts: ports.filter { $0 != mainPort }))
    service.macPort = mainPort?.mac
    service.scheme = known.scheme
    return service
  }

  private mutating func source(of entry: Node.Entry, values: [String: Node]) throws -> ServiceSource {
    if let build = values["build"], !build.isNull { return .build(try self.build(build, of: entry.key)) }
    guard let image = values["image"]?.text, !image.isEmpty else {
      throw ComposeError.invalid(line: entry.line, reason: "\(entry.key) needs an image or a build folder.")
    }
    return .image(image)
  }

  private mutating func build(_ node: Node, of service: String) throws -> BuildSettings {
    if let folder = node.text { return BuildSettings(folder: folder) }
    let entries = try node.entries()
    note(entries, notIn: ["context", "dockerfile", "target", "args"], under: "\(service).build")
    let values = Dictionary(entries.map { ($0.key, $0.value) }) { $1 }
    var build = BuildSettings(folder: values["context"]?.text ?? ".")
    build.dockerfile = values["dockerfile"]?.text
    build.target = values["target"]?.text
    build.arguments = try values["args"].map(pairs) ?? [:]
    return build
  }

  private mutating func settings(
    of service: String, values: [String: Node], morePorts: [PortMapping]
  ) throws -> ServiceSettings {
    var settings = ServiceSettings()
    let volumes = VolumeReader(folder: folder, service: service)
    settings.morePorts = morePorts
    settings.command = try values["command"].map(command) ?? []
    settings.environment = try environment(values)
    settings.volumes = try values["volumes"]?.items().map(volumes.volume) ?? []
    settings.dependsOn = try values["depends_on"].map { try dependencies($0, of: service) } ?? []
    settings.healthCheck = try values["healthcheck"].flatMap { try healthCheck($0, of: service) }
    settings.restart = try values["restart"].map(restart) ?? .never
    return settings
  }

  private func command(_ node: Node) throws -> [String] {
    guard let text = node.text else { return try node.texts() }
    return ShellWords.split(text)
  }

  private func environment(_ values: [String: Node]) throws -> [String: String] {
    let files = try values["env_file"].map(envFiles) ?? [:]
    return files.merging(try values["environment"].map(pairs) ?? [:]) { $1 }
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

  private func pairs(_ node: Node) throws -> [String: String] {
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

  private mutating func dependencies(_ node: Node, of service: String) throws -> [String] {
    guard node.mapping != nil else { return try node.texts() }
    return try node.entries().map { entry in
      let options = try entry.value.entries()
      let path = "\(service).depends_on.\(entry.key)"
      note(options, notIn: ["condition"], under: path)
      if let condition = options.first(where: { $0.value.text == "service_completed_successfully" }) {
        unsupportedKeys.append(UnsupportedKey(name: "\(path).condition", line: condition.line))
      }
      return entry.key
    }
  }

  private mutating func healthCheck(_ node: Node, of service: String) throws -> HealthCheck? {
    let entries = try node.entries()
    note(
      entries, notIn: ["test", "interval", "timeout", "start_period", "retries", "disable"],
      under: "\(service).healthcheck")
    let values = Dictionary(entries.map { ($0.key, $0.value) }) { $1 }
    guard let test = values["test"], values["disable"]?.text != "true" else { return nil }
    guard let command = try healthCommand(test) else { return nil }
    var check = HealthCheck(command: command)
    check.interval = try values["interval"].map(duration) ?? check.interval
    check.timeout = try values["timeout"].map(duration) ?? check.timeout
    check.startPeriod = try values["start_period"].map(duration) ?? check.startPeriod
    check.retries = values["retries"]?.text.flatMap { Int($0) } ?? check.retries
    return check
  }

  private func healthCommand(_ node: Node) throws -> [String]? {
    if let text = node.text { return ["/bin/sh", "-c", text] }
    let words = try node.texts()
    switch words.first {
    case "NONE": return nil
    case "CMD": return Array(words.dropFirst())
    case "CMD-SHELL": return ["/bin/sh", "-c"] + words.dropFirst()
    default: throw node.invalid("A health check starts with CMD, CMD-SHELL or NONE.")
    }
  }

  private func duration(_ node: Node) throws -> Duration {
    guard let duration = Duration(composeText: try node.requiredText()) else {
      throw node.invalid("Expected a time such as 10s or 1m30s.")
    }
    return duration
  }

  private func restart(_ node: Node) throws -> RestartPolicy {
    let text = try node.requiredText()
    switch text.prefix(while: { $0 != ":" }) {
    case "no", "false": return .never
    case "always", "unless-stopped": return .always
    case "on-failure": return .onFailure
    default: throw node.invalid("“\(text)” is not a restart setting.")
    }
  }

  private func checkDependencies(of services: [Service], in node: Node) throws {
    let names = Set(services.map(\.name))
    for (service, entry) in zip(services, try node.entries()) {
      if let missing = service.settings.dependsOn.first(where: { !names.contains($0) }) {
        throw ComposeError.invalid(
          line: entry.line, reason: "\(service.name) depends on \(missing), which is not in the file.")
      }
    }
  }

  private mutating func note(_ entries: [Node.Entry], notIn supported: Set<String>, under path: String? = nil)
  {
    for entry in entries where !supported.contains(entry.key) && !entry.key.hasPrefix("x-") {
      let name = [path, entry.key].compactMap(\.self).joined(separator: ".")
      unsupportedKeys.append(UnsupportedKey(name: name, line: entry.line))
    }
  }
}
