import Foundation

struct RunArguments {
  let service: Service
  let names: ProjectNames
  let hostsFile: URL

  var configHash: String {
    StableHash.text(of: settings.joined(separator: "\n"))
  }

  var all: [String] {
    ["run", "--detach", "--progress", "none"] + labels + settings
  }

  private var labels: [String] {
    [
      (ContainerLabel.project, names.network),
      (ContainerLabel.service, service.name),
      (ContainerLabel.configHash, configHash),
    ].flatMap { ["--label", "\($0)=\($1)"] }
  }

  private var settings: [String] {
    [
      "--name", names.container(for: service.id),
      "--network", names.network,
      "--volume", "\(hostsFile.path):/etc/hosts",
    ] + ports + environment + [service.source]
  }

  private var ports: [String] {
    guard let macPort = service.macPort else { return [] }
    return ["--publish", "127.0.0.1:\(macPort):\(service.containerPort)"]
  }

  private var environment: [String] {
    service.environment.sorted { $0.key < $1.key }.flatMap { ["--env", "\($0.key)=\($0.value)"] }
  }
}
