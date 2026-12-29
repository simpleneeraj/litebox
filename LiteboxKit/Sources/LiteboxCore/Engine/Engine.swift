public protocol Engine: Sendable {
  func start(_ service: Service, in project: Project) async throws
  func stop(_ services: [Service], in project: Project) async throws
  func condition(of service: Service, in project: Project) async throws -> ServiceCondition
  func readiness(of service: Service, in project: Project) async throws -> Readiness
  func megabytes(of service: Service, in project: Project) async throws -> Int
  func lastLines(of service: Service, in project: Project) async throws -> [String]
  func logs(of service: Service, in project: Project) -> AsyncStream<String>
}
