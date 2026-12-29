struct NewVolume {
  let name: String
  let project: String
  let path: String
  let image: String

  private static let mount = "/litebox-volume"

  var create: [String] {
    ["volume", "create", "--label", "\(ContainerLabel.project)=\(project)", name]
  }

  var fill: [String] {
    [
      "run", "--rm", "--progress", "none", "--network", "none", "--user", "0", "--entrypoint", "/bin/sh",
      "--volume", "\(name):\(Self.mount)", image,
      "-c", #"rm -rf "$1/lost+found"; if [ -d "$0" ]; then cp -a "$0/." "$1/"; fi"#, path, Self.mount,
    ]
  }
}
