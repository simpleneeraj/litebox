public struct Pace: Sendable {
  var readyCheck = Duration.seconds(1)
  var crashCheck = Duration.seconds(3)
  var settling = Duration.seconds(2)
  var longestPortWait = Duration.seconds(120)

  public init() {}
}
