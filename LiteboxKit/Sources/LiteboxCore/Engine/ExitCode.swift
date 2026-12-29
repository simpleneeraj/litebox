enum ExitCode {
  static func last(of container: String, in bootLog: String) -> Int? {
    let start = "id: \(container), status: "
    let line = bootLog.split(separator: "\n").last {
      $0.contains(start) && $0.contains("managed process exit")
    }
    guard let line, let status = line.range(of: start)?.upperBound else { return nil }
    return Int(line[status...].prefix { $0.isNumber })
  }
}
