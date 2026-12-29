import Yams

extension RestartPolicy {
  init(_ node: Node) throws {
    let text = try node.requiredText()
    switch text.prefix(while: { $0 != ":" }) {
    case "no", "false": self = .never
    case "always", "unless-stopped": self = .always
    case "on-failure": self = .onFailure
    default: throw node.invalid("“\(text)” is not a restart setting.")
    }
  }
}
