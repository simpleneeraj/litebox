import LiteboxCore

nonisolated enum ServerLight {
  case off
  case running
  case blocked

  init(_ state: ServiceState) {
    switch state {
    case .off, .waiting, .starting: self = .off
    case .running: self = .running
    case .blocked: self = .blocked
    }
  }
}
