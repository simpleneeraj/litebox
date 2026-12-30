public enum Platform: String, Sendable {
  case appleSilicon = "linux/arm64"
  case intel = "linux/amd64"

  init?(architecture: String) {
    switch architecture.lowercased() {
    case "arm64", "aarch64": self = .appleSilicon
    case "amd64", "x86_64", "x86-64": self = .intel
    default: return nil
    }
  }

  init?(composeText: String) {
    let parts = composeText.split(separator: "/", omittingEmptySubsequences: false).map(String.init)
    let isLinux = parts.count == 1 || parts[0].lowercased() == "linux"
    guard isLinux, parts.count <= 3 else { return nil }
    self.init(architecture: parts.count == 1 ? parts[0] : parts[1])
  }
}
