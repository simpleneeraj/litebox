@testable import LiteboxCore

actor StateLog {
  private(set) var entries: [(service: String, state: ServiceState)] = []

  func add(_ service: String, _ state: ServiceState) {
    entries.append((service, state))
  }

  var readyOrder: [String] {
    entries.filter(\.state.isReady).map(\.service)
  }

  func states(of service: String) -> [ServiceState] {
    entries.filter { $0.service == service }.map(\.state)
  }

  func waits(for count: Int) async -> Bool {
    for _ in 1...300 {
      if readyOrder.count >= count { return true }
      try? await Task.sleep(for: .milliseconds(100))
    }
    return false
  }
}
