struct PortChoices: Equatable, Sendable {
  private static let closed = "closed"

  private var choices: [Int: PortChoice] = [:]

  init() {}

  init(label: String) {
    for entry in label.split(separator: ",") {
      let parts = entry.split(separator: ":")
      guard parts.count == 2, let port = Int(parts[0]) else { continue }
      if parts[1] == Self.closed {
        choices[port] = .closed
      } else if let macPort = Int(parts[1]) {
        choices[port] = .moved(to: macPort)
      }
    }
  }

  var label: String? {
    guard !choices.isEmpty else { return nil }
    return choices.sorted { $0.key < $1.key }.map { port, choice in
      switch choice {
      case .moved(let macPort): "\(port):\(macPort)"
      case .closed: "\(port):\(Self.closed)"
      }
    }.joined(separator: ",")
  }

  func macPort(for port: Int) -> Int? {
    switch choices[port] {
    case .moved(let macPort): macPort
    case .closed: nil
    case nil: port
    }
  }

  mutating func fillGaps(from saved: PortChoices) {
    choices.merge(saved.choices) { current, _ in current }
  }

  mutating func set(_ choice: PortChoice, for port: Int) {
    choices[port] = choice
  }
}
