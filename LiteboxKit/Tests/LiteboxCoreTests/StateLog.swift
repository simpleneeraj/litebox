@testable import LiteboxCore

actor StateLog {
  private(set) var services: [Service] = []

  func add(_ service: Service) {
    services.append(service)
  }

  var readyOrder: [String] {
    services.filter(\.state.isReady).map(\.name)
  }

  func states(of service: String) -> [ServiceState] {
    services.filter { $0.name == service }.map(\.state)
  }

  func waits(for count: Int) async -> Bool {
    for _ in 1...300 {
      if readyOrder.count >= count { return true }
      try? await Task.sleep(for: .milliseconds(100))
    }
    return false
  }
}
