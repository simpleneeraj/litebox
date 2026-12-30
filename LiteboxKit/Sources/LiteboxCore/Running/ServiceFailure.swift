import Foundation

public struct ServiceFailure: Error, Equatable, Sendable {
  public enum Remedy: Sendable {
    case restart
    case downloadAnyway
  }

  enum Lifetime {
    case whileRunning
    case whileOff
  }

  public let title: String
  public let nextStep: String
  public let lastLines: [String]
  public private(set) var remedy: Remedy?
  private(set) var lifetime: Lifetime?

  public init(title: String, nextStep: String, lastLines: [String]) {
    self.title = title
    self.nextStep = nextStep
    self.lastLines = lastLines
  }

  public var canDownloadAnyway: Bool { remedy == .downloadAnyway }

  private init(title: String, restart nextStep: String, lastLines: [String]) {
    self.init(title: title, nextStep: nextStep, lastLines: lastLines)
    remedy = .restart
  }

  static func stopped(_ service: Service, exitCode: Int?, lastLines: [String]) -> ServiceFailure {
    let code = exitCode.map { " with exit code \($0)" } ?? ""
    return ServiceFailure(
      title: "\(service.name) stopped\(code)", restart: "Read its last log lines, then restart it.",
      lastLines: lastLines)
  }

  static func keepsStopping(_ service: Service, lastLines: [String]) -> ServiceFailure {
    ServiceFailure(
      title: "\(service.name) stopped \(RestartHistory.limit) times in a minute",
      restart: "\(Product.name) stopped trying. Read its last log lines, then restart it.",
      lastLines: lastLines)
  }

  static func notReady(_ service: Service, lastLines: [String]) -> ServiceFailure {
    guard service.settings.healthCheck == nil, let port = service.containerPort else {
      return ServiceFailure(
        title: "\(service.name) didn’t pass its health check",
        restart: "Check the healthcheck in the Compose file and the log, then restart it.",
        lastLines: lastLines)
    }
    return ServiceFailure(
      title: "\(service.name) didn’t open port \(port)",
      restart: "Make sure it listens on 0.0.0.0 and port \(port), then restart it.", lastLines: lastLines)
  }

  static func outdated(_ service: Service) -> ServiceFailure {
    ServiceFailure(
      title: "\(service.name) runs with older settings", restart: "Restart it to use the current ones.",
      lastLines: [])
  }

  static func notStopped(_ error: any Error) -> ServiceFailure {
    var failure = engine(error)
    failure.lifetime = .whileRunning
    return failure
  }

  static func notStarted(_ error: any Error) -> ServiceFailure {
    var failure = engine(error)
    failure.lifetime = .whileOff
    return failure
  }

  public static func engine(_ error: any Error) -> ServiceFailure {
    if let failure = error as? ServiceFailure { return failure }
    let explained = error as? any LocalizedError
    var failure = ServiceFailure(
      title: explained?.errorDescription ?? "The container engine didn’t respond",
      nextStep: explained?.recoverySuggestion ?? "Try again.",
      lastLines: [explained?.failureReason].compactMap(\.self))
    if error is LowDiskSpace { failure.remedy = .downloadAnyway }
    return failure
  }
}
