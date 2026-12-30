import Yams

extension ServiceReader {
  func platform(_ node: Node, of service: String) throws -> Platform? {
    guard let text = node.text, !text.isEmpty else { return nil }
    guard let platform = Platform(composeText: text) else {
      throw node.invalid(
        "\(service) asks for \(text), but this Mac runs only linux/arm64 and linux/amd64.")
    }
    return platform
  }
}
