public struct Project: Identifiable, Equatable, Sendable {
  public let name: String
  public let folder: String
  public private(set) var services: [Service]

  public init(name: String, folder: String, servicesInStartOrder: [Service]) {
    self.name = name
    self.folder = folder
    services = servicesInStartOrder
  }

  public var id: String { folder }

  public var phase: ProjectPhase {
    if blockedService != nil || services.contains(where: { $0.state.failure != nil }) { return .blocked }
    if services.allSatisfy({ $0.state == .off }) { return .off }
    let ready = services.count { $0.state.isReady }
    if ready == services.count { return .running }
    let isStarting = services.contains { [.waiting, .starting].contains($0.state) }
    return isStarting ? .starting(ready: ready) : .partlyRunning(ready: ready)
  }

  public var blockedService: Service? {
    services.first { conflict(of: $0) != nil }
  }

  public var conflict: PortConflict? {
    blockedService.flatMap(conflict)
  }

  public var megabytes: Int {
    services.compactMap(\.state.megabytes).reduce(0, +)
  }

  public var website: Service? {
    services.last { $0.kind == .website && $0.macPort != nil }
  }

  public func service(_ id: Service.ID) -> Service? {
    services.first { $0.id == id }
  }

  public mutating func setState(_ state: ServiceState, of id: Service.ID) {
    guard let index = services.firstIndex(where: { $0.id == id }) else { return }
    services[index].state = state
  }

  public mutating func queueServices() {
    for index in services.indices where !services[index].state.isReady {
      services[index].state = .waiting
    }
  }

  public mutating func restore(_ states: [Service.ID: ServiceState]) {
    for index in services.indices {
      services[index].state = states[services[index].id] ?? .off
    }
  }

  func withSavedPorts(of containers: [ServiceContainer]) -> Project {
    var project = self
    for container in containers {
      guard let index = services.firstIndex(where: { $0.id == container.service }) else { continue }
      project.services[index].portChoices.fillGaps(from: container.portChoices)
    }
    return project
  }

  public mutating func replace(_ service: Service) {
    guard let index = services.firstIndex(where: { $0.id == service.id }) else { return }
    services[index] = service
  }

  public mutating func turnOff() {
    for index in services.indices {
      services[index].state = .off
    }
  }

  public mutating func apply(_ fix: PortFix) {
    guard let conflict, let index = services.firstIndex(where: { $0.id == blockedService?.id })
    else { return }
    switch fix {
    case .useFreePort: services[index].choose(.moved(to: conflict.freePort), insteadOf: conflict.port)
    case .keepClosed: services[index].choose(.closed, insteadOf: conflict.port)
    case .tryAgain: break
    }
    services[index].state = .off
  }

  private func conflict(of service: Service) -> PortConflict? {
    guard case .blocked(let conflict) = service.state else { return nil }
    return conflict
  }
}
