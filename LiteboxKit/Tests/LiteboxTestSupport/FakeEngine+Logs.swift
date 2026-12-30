@testable import LiteboxCore

extension FakeEngine {
  func lastLines(_ count: Int, of service: Service, in project: Project) -> [String] { ["last line"] }

  nonisolated func logs(of service: Service, in project: Project) -> AsyncStream<String> {
    AsyncStream { continuation in
      continuation.yield("new line")
      continuation.finish()
    }
  }
}
