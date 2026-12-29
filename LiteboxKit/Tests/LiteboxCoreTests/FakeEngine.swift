@testable import LiteboxCore

actor FakeEngine: Engine {
  private(set) var starts: [String] = []
  private var conditions: [String: [ServiceCondition]] = [:]
  private var readiness: [String: [Readiness]] = [:]
  private var errors: [String: any Error] = [:]

  func setConditions(_ conditions: [ServiceCondition], of service: String) {
    self.conditions[service] = conditions
  }

  func setReadiness(_ readiness: [Readiness], of service: String) {
    self.readiness[service] = readiness
  }

  func setError(_ error: any Error, of service: String) {
    errors[service] = error
  }

  func start(_ service: Service, in project: Project) throws {
    starts.append(service.name)
    if let error = errors[service.name] { throw error }
  }

  func stop(_ services: [Service], in project: Project) {}

  func condition(of service: Service, in project: Project) -> ServiceCondition {
    next(in: &conditions[service.name, default: []]) ?? .running
  }

  func readiness(of service: Service, in project: Project) -> Readiness {
    next(in: &readiness[service.name, default: []]) ?? .ready
  }

  func megabytes(of service: Service, in project: Project) -> Int { 10 }

  func lastLines(of service: Service, in project: Project) -> [String] { ["last line"] }

  nonisolated func logs(of service: Service, in project: Project) -> AsyncStream<String> {
    AsyncStream { $0.finish() }
  }

  private func next<Value>(in values: inout [Value]) -> Value? {
    values.count > 1 ? values.removeFirst() : values.first
  }
}
