struct NewVolume {
  let name: String
  let project: String
  let path: String
  let image: String
  let platform: Platform

  private static let mount = "/litebox-volume"

  var filler: String { "litebox-filler-\(StableHash.text(of: name))" }

  var create: [String] {
    ["volume", "create", "--label", "\(ContainerLabel.project)=\(project)", name]
  }

  var fill: [String] {
    [
      "run", "--rm", "--name", filler, "--progress", "none", "--network", "none", "--user", "0",
      "--platform", platform.rawValue, "--entrypoint", "/bin/sh",
      "--volume", "\(name):\(Self.mount)", image,
      "-c", #"rm -rf "$1/lost+found"; if [ -d "$0" ]; then cp -a "$0/." "$1/"; fi"#, path, Self.mount,
    ]
  }
}
