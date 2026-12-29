public struct HealthCheck: Equatable, Sendable {
  public let command: [String]
  public var interval = Duration.seconds(30)
  public var timeout = Duration.seconds(30)
  public var startPeriod = Duration.zero
  public var retries = 3

  public init(command: [String]) {
    self.command = command
  }
}
