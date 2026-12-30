struct PortCheck {
  private static let firstOpenToEveryone = 1024
  private static let last = 65535

  let project: Project
  let listeners: [PortListener]
  let runningContainers: [ServiceContainer]
  var answers: (Int) -> Bool = LocalPort.answers

  func conflict(of service: Service, on ports: [PortMapping]) -> PortConflict? {
    let ownContainer = ProjectNames(project).container(for: service.id)
    for port in ports {
      let container = runningContainers.first { $0.publishes(port) }
      let listener = listeners.first { $0.port == port.mac && $0.isUDP == port.isUDP }
      let isTaken = listener != nil || (!port.isUDP && answers(port.mac))
      guard container?.id != ownContainer, isTaken else { continue }
      return PortConflict(
        port: port.mac, owner: owner(of: listener, container: container),
        freePort: freePort(insteadOf: port.mac))
    }
    return nil
  }

  private func owner(of listener: PortListener?, container: ServiceContainer?) -> PortOwner? {
    guard let owner = listener?.owner else { return nil }
    return PortOwner(program: container?.displayName ?? owner.program, processID: owner.processID)
  }

  private func freePort(insteadOf port: Int) -> Int {
    let used = Set(listeners.map(\.port) + project.services.flatMap(\.publishedPorts).map(\.mac))
    let isFree = { !used.contains($0) && !answers($0) }
    let start = port < Self.firstOpenToEveryone ? port + 8000 : port + 1
    return (start..<Self.last + 1).first(where: isFree)
      ?? (Self.firstOpenToEveryone..<port).first(where: isFree) ?? port
  }
}
