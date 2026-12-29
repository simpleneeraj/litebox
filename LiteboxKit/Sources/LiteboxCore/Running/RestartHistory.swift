struct RestartHistory {
  static let limit = 5
  private static let window = Duration.seconds(60)

  private var stops: [ContinuousClock.Instant] = []

  mutating func allowsRestart(afterStopAt instant: ContinuousClock.Instant) -> Bool {
    stops = stops.filter { instant - $0 < Self.window } + [instant]
    return stops.count < Self.limit
  }
}
