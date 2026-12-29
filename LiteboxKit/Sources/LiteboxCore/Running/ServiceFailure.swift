public struct ServiceFailure: Error, Equatable, Sendable {
  public let title: String
  public let nextStep: String
  public let lastLines: [String]

  public init(title: String, nextStep: String, lastLines: [String]) {
    self.title = title
    self.nextStep = nextStep
    self.lastLines = lastLines
  }

  static func stopped(_ service: Service, exitCode: Int?, lastLines: [String]) -> ServiceFailure {
    let code = exitCode.map { " with exit code \($0)" } ?? ""
    return ServiceFailure(
      title: "\(service.name) stopped\(code)", nextStep: "Read its last log lines, then restart it.",
      lastLines: lastLines)
  }

  static func keepsStopping(_ service: Service, lastLines: [String]) -> ServiceFailure {
    ServiceFailure(
      title: "\(service.name) stopped \(RestartHistory.limit) times in a minute",
      nextStep: "\(Product.name) stopped trying. Read its last log lines, then restart it.",
      lastLines: lastLines)
  }

  static func notReady(_ service: Service, lastLines: [String]) -> ServiceFailure {
    guard service.settings.healthCheck == nil, let port = service.containerPort else {
      return ServiceFailure(
        title: "\(service.name) didn’t pass its health check",
        nextStep: "Check the healthcheck in the Compose file and the log, then restart it.",
        lastLines: lastLines)
    }
    return ServiceFailure(
      title: "\(service.name) didn’t open port \(port)",
      nextStep: "Make sure it listens on 0.0.0.0 and port \(port), then restart it.", lastLines: lastLines)
  }

  static func outdated(_ service: Service) -> ServiceFailure {
    ServiceFailure(
      title: "\(service.name) runs with older settings", nextStep: "Restart it to use the current ones.",
      lastLines: [])
  }

  public static func engine(_ error: any Error) -> ServiceFailure {
    let error = error as? EngineError
    let title = error?.errorDescription ?? "The container engine didn’t respond"
    return ServiceFailure(
      title: title, nextStep: error?.recoverySuggestion ?? "Try again.",
      lastLines: [error?.failureReason].compactMap(\.self))
  }
}
