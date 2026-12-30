import Foundation
import Synchronization

@testable import LiteboxCore

actor FakeEngine: Engine {
  private(set) var starts: [String] = []
  var restarts: [String] = []
  var conditions: [String: [ServiceCondition]] = [:]
  var readiness: [String: [Readiness]] = [:]
  private(set) var serviceStarts = 0
  var engineStatus = EngineStatus.running
  var startError: (any Error)?
  private(set) var startedPorts: [Int?] = []
  var savedPorts: [ServiceContainer] = []
  var savedPortsError: (any Error)?
  var platforms: [String: Platform] = [:]
  var errorPorts: [String: Int] = [:]
  var errors: [String: any Error] = [:]
  var restoreError: (any Error)?
  var restoredStates: [String: ServiceState] = [:]
  private(set) var stops: [[String]] = []
  private(set) var removedVolumes: [ProjectVolume] = []
  private(set) var nameChecks = 0
  var projectVolumes: [ProjectVolume] = []
  var running: Set<String> = []
  var nameError: (any Error)?
  var whileMeasuring: (@Sendable () async throws -> Void)?
  private let isBusy: Bool
  let lockCount = Mutex(0)
  let support = URL.temporaryDirectory.appending(path: UUID().uuidString)

  init(isBusy: Bool = false) {
    self.isBusy = isBusy
  }

  deinit {
    try? FileManager.default.removeItem(at: support)
  }

  func status() -> EngineStatus { engineStatus }

  func startService(isFirstStart: Bool) throws {
    serviceStarts += 1
    if let startError { throw startError }
  }

  nonisolated func lock(_ project: Project) throws -> ProjectLock {
    lockCount.withLock { $0 += 1 }
    if isBusy { throw EngineError.projectBusy(project.name) }
    return try ProjectLock(project: project, support: support)
  }

  func restored(_ project: Project) throws -> Project {
    if let restoreError { throw restoreError }
    var project = project.withSavedPorts(of: savedPorts)
    project.restore(restoredStates)
    return project
  }

  func containers(of project: Project) -> [ServiceContainer] {
    running.sorted().map { container($0, isRunning: true) }
  }

  func withSavedPorts(_ project: Project) throws -> Project {
    if let savedPortsError { throw savedPortsError }
    return project.withSavedPorts(of: savedPorts)
  }

  func start(_ service: Service, in project: Project) throws -> Platform {
    starts.append(service.name)
    startedPorts.append(service.macPort)
    if let error = errors[service.name],
      errorPorts[service.name, default: service.macPort ?? 0] == service.macPort ?? 0
    {
      throw error
    }
    return platforms[service.name] ?? .appleSilicon
  }

  func stop(_ project: Project) throws {
    try Task.checkCancellation()
    let services = project.services.map(\.name)
    stops.append(services + running.subtracting(services).sorted())
  }

  func stop(_ services: [Service], in project: Project) throws {
    try Task.checkCancellation()
    stops.append(services.map(\.name))
  }

  func condition(of service: Service, in project: Project) -> ServiceCondition {
    next(in: &conditions[service.name, default: []]) ?? .running
  }

  func readiness(of service: Service, in project: Project) -> Readiness {
    next(in: &readiness[service.name, default: []]) ?? .ready
  }

  func megabytes(of service: Service, in project: Project) -> Int? { 10 }

  func shell(in service: Service, of project: Project, hasTerminal: Bool) throws -> ShellCommand {
    guard running.contains(service.name) else { throw EngineError.notRunning(service: service.name) }
    return ShellCommand(program: "container", arguments: hasTerminal ? ["--tty"] : [])
  }

  func remove(_ volumes: [ProjectVolume], of project: Project) { removedVolumes += volumes }

  func hasRunningContainers() -> Bool { !running.isEmpty }

  func checkServiceNames() throws {
    nameChecks += 1
    if let nameError { throw nameError }
  }

  private func next<Value>(in values: inout [Value]) -> Value? {
    values.count > 1 ? values.removeFirst() : values.first
  }
}
