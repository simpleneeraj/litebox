public enum ServiceState: Equatable, Sendable {
  case off
  case waiting
  case starting
  case running(megabytes: Int?)
  case finished
  case blocked(PortConflict)
  case failed(ServiceFailure)

  public var isRunning: Bool {
    if case .running = self { true } else { false }
  }

  public var isReady: Bool { isRunning || self == .finished }

  public var mayHaveRunningContainer: Bool {
    switch self {
    case .off, .waiting, .finished, .blocked: false
    case .starting, .running, .failed: true
    }
  }

  var isProblem: Bool {
    switch self {
    case .failed, .blocked: true
    case .off, .waiting, .starting, .running, .finished: false
    }
  }

  public var megabytes: Int? {
    guard case .running(let megabytes) = self else { return nil }
    return megabytes
  }

  public var failure: ServiceFailure? {
    guard case .failed(let failure) = self else { return nil }
    return failure
  }
}
