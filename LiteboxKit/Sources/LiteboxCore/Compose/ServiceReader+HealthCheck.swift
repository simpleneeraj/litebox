import Yams

extension ServiceReader {
  mutating func healthCheck(_ node: Node, of service: String) throws -> HealthCheck? {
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
}
