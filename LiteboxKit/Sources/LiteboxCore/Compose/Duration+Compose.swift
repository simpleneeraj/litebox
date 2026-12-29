extension Duration {
  init?(composeText text: String) {
    let parts = text.matches(of: /([0-9]+(?:\.[0-9]+)?)(us|ms|s|m|h)/)
    guard !parts.isEmpty, parts.map(\.output.0).joined() == text else { return nil }
    let seconds: [Substring: Double] = ["us": 0.000_001, "ms": 0.001, "s": 1, "m": 60, "h": 3600]
    self = .seconds(parts.reduce(0) { $0 + (Double($1.output.1) ?? 0) * (seconds[$1.output.2] ?? 0) })
  }
}
