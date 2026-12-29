public protocol Engine: Sendable {
  func start(_ service: Service, in project: Project) async throws -> Int
  func stop(_ project: Project) async
  func logs(of service: Service, in project: Project) -> AsyncStream<String>
}
