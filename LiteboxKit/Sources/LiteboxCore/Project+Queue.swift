extension Project {
  public mutating func queueServices() {
    for service in services where !service.state.isReady {
      setState(.waiting, of: service.id)
    }
  }

  public mutating func queueRestart(of id: Service.ID) {
    for service in services where service.id == id || service.state == .starting {
      setState(.waiting, of: service.id)
    }
  }
}
