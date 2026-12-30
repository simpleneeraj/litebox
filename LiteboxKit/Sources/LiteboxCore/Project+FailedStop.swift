extension Project {
  public mutating func showFailedStop(
    of id: Service.ID? = nil, startingFrom earlier: Project, error: any Error
  ) {
    for service in earlier.services where service.state.mayHaveRunningContainer {
      guard id == nil || service.id == id else { continue }
      setState(.failed(.notStopped(error)), of: service.id)
    }
  }
}
