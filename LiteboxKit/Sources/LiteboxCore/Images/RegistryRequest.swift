struct RegistryRequest {
  private static let dockerHub = "docker.io"

  let registry: String
  let image: String?
  let status: Int?

  init?(reason: String) {
    if let match = reason.firstMatch(of: /hostname ([\w.:\-]+)/) {
      registry = Self.publicName(of: match.1)
      image = nil
      status = nil
      return
    }
    guard let match = reason.firstMatch(of: /https?:\/\/([^\/\s]+)(\S*) failed with response: (\d+)/) else {
      return nil
    }
    registry = Self.publicName(of: match.1)
    image = match.2.wholeMatch(of: /\/v2\/(?:library\/)?(.+)\/manifests\/(.+)/).map { "\($0.1):\($0.2)" }
    status = Int(match.3)
  }

  static func registry(of image: String) -> String {
    let parts = image.split(separator: "/", maxSplits: 1)
    guard parts.count == 2, isHost(parts[0]) else { return dockerHub }
    return publicName(of: parts[0])
  }

  private static func isHost(_ name: Substring) -> Bool {
    name == "localhost" || name.contains { ".:".contains($0) }
  }

  private static func publicName(of host: Substring) -> String {
    let isDockerHub = ".\(host)".hasSuffix(".\(dockerHub)")
    return isDockerHub ? dockerHub : String(host)
  }
}
