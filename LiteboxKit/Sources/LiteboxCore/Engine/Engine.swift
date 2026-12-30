public protocol Engine: Sendable {
  func lock(_ project: Project) throws -> ProjectLock
  func folders() async throws -> [String]
  func restored(_ project: Project) async throws -> Project
  func withSavedPorts(_ project: Project) async throws -> Project
  func start(_ service: Service, in project: Project) async throws
  func stop(_ services: [Service], in project: Project) async throws
  func condition(of service: Service, in project: Project) async throws -> ServiceCondition
  func readiness(of service: Service, in project: Project) async throws -> Readiness
  func megabytes(of service: Service, in project: Project) async throws -> Int
  func lastLines(of service: Service, in project: Project) async throws -> [String]
  func logs(of service: Service, in project: Project) -> AsyncStream<String>
}
