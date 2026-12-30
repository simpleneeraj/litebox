import LiteboxCore

extension PortConflict {
  var hasFreePort: Bool { freePort != port }

  func failure(of service: Service) -> ServiceFailure {
    ServiceFailure(title, why: reason(for: service.name), nextStep: nextStep)
  }

  private var nextStep: String {
    guard hasFreePort else { return "Close that program, then try again." }
    return "Close that program, or run litebox up --free-ports to use port \(freePort) instead."
  }
}
