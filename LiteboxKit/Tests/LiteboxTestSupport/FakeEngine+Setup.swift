@testable import LiteboxCore

extension FakeEngine {
  func setConditions(_ conditions: [ServiceCondition], of service: String) {
    self.conditions[service] = conditions
  }

  func setReadiness(_ readiness: [Readiness], of service: String) {
    self.readiness[service] = readiness
  }

  func setPlatform(_ platform: Platform, of service: String) {
    platforms[service] = platform
  }

  func setError(_ error: any Error, of service: String, onPort port: Int? = nil) {
    errors[service] = error
    errorPorts[service] = port
  }

  func setSavedPorts(_ label: String, of service: String) {
    savedPorts.append(container(service, isRunning: false, portChoices: PortChoices(label: label)))
  }

  func setSavedPortsError(_ error: any Error) {
    savedPortsError = error
  }

  func setRunning(_ services: Set<String>) {
    running = services
  }

  func setRestoredState(_ state: ServiceState, of service: String) {
    restoredStates[service] = state
  }

  func setRestoreError(_ error: any Error) {
    restoreError = error
  }

  func setVolumes(_ volumes: [ProjectVolume]) {
    projectVolumes = volumes
  }

  func setNameError(_ error: any Error) {
    nameError = error
  }

  func setWhileMeasuring(_ work: @escaping @Sendable () async throws -> Void) {
    whileMeasuring = work
  }

  func setStatus(_ status: EngineStatus) {
    engineStatus = status
  }

  func setStartError(_ error: any Error) {
    startError = error
  }

  func container(
    _ service: String, isRunning: Bool, portChoices: PortChoices = PortChoices()
  ) -> ServiceContainer {
    ServiceContainer(
      id: service, service: service, isRunning: isRunning, address: nil, startDate: nil, folder: nil,
      configHash: nil, portChoices: portChoices)
  }
}
