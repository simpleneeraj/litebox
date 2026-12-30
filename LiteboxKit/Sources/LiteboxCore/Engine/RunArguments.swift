import Foundation

struct RunArguments {
  let service: Service
  let names: ProjectNames
  var platform: Platform
  private let folder: URL
  private let isTest: Bool
  private let hostsFile: URL

  init(service: Service, project: Project, hostsFile: URL) {
    self.service = service
    self.hostsFile = hostsFile
    platform = service.settings.platform ?? .appleSilicon
    names = ProjectNames(project)
    isTest = project.isTest
    folder = URL(filePath: project.folder, directoryHint: .isDirectory)
  }

  var configHash: String {
    StableHash.text(of: (settings + portChoices + chosenPlatform).joined(separator: "\n"))
  }

  var all: [String] {
    ["run", "--detach", "--progress", "none", "--platform", platform.rawValue] + labels + portChoices
      + settings
  }

  func build(_ settings: BuildSettings, platform: Platform) -> [String] {
    let context = URL(filePath: settings.folder, directoryHint: .isDirectory, relativeTo: folder)
      .standardizedFileURL
    let file = settings.dockerfile.map {
      ["--file", URL(filePath: $0, relativeTo: context).standardizedFileURL.path]
    }
    let target = settings.target.map { ["--target", $0] }
    let values = settings.arguments.sorted { $0.key < $1.key }
      .flatMap { ["--build-arg", "\($0.key)=\($0.value)"] }
    return [
      "build", "--progress", "plain", "--platform", platform.rawValue, "--tag", names.image(for: service),
    ]
      + (file ?? []) + (target ?? []) + values + [context.path]
  }

  var newVolumes: [NewVolume] {
    service.settings.volumes.compactMap { volume in
      guard case .volume(let name) = volume.source else { return nil }
      return NewVolume(
        name: names.volume(name), project: names.network, path: volume.path,
        image: names.image(for: service), platform: platform)
    }
  }

  private var labels: [String] {
    [
      (ContainerLabel.project, names.network),
      (ContainerLabel.service, service.name),
      (ContainerLabel.configHash, configHash),
    ].flatMap { ["--label", "\($0)=\($1)"] } + folderLabel
  }

  private var folderLabel: [String] {
    isTest ? [] : ["--label", "\(ContainerLabel.folder)=\(folder.path)"]
  }

  private var portChoices: [String] {
    service.portChoices.label.map { ["--label", "\(ContainerLabel.portChoices)=\($0)"] } ?? []
  }

  private var chosenPlatform: [String] {
    [service.settings.platform?.rawValue].compactMap(\.self)
  }

  private var settings: [String] {
    [
      "--name", names.container(for: service.id),
      "--network", names.network,
      "--volume", "\(hostsFile.path):/etc/hosts",
    ] + volumes + ports + environment + [names.image(for: service)] + service.settings.command
  }

  private var volumes: [String] {
    service.settings.volumes.flatMap { volume in
      let source =
        switch volume.source {
        case .folder(let path): path
        case .volume(let name): names.volume(name)
        }
      return ["--volume", "\(source):\(volume.path)\(volume.isReadOnly ? ":ro" : "")"]
    }
  }

  private var ports: [String] {
    service.publishedPorts.flatMap {
      ["--publish", "127.0.0.1:\($0.mac):\($0.container)/\($0.isUDP ? "udp" : "tcp")"]
    }
  }

  private var environment: [String] {
    service.settings.environment.sorted { $0.key < $1.key }.flatMap { ["--env", "\($0.key)=\($0.value)"] }
  }
}
