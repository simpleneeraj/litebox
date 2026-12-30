import Testing

@testable import LiteboxCore

struct LocalPortTests {
  @Test func aLocalPortAnswersOnlyWhileAProgramListens() async throws {
    let listener = try LocalListener()
    #expect(LocalPort.answers(listener.port))
    listener.stop()
    for _ in 1...50 where LocalPort.answers(listener.port) {
      try await Task.sleep(for: .milliseconds(20))
    }
    #expect(!LocalPort.answers(listener.port))
    #expect(!LocalPort.answers(99_999))
  }
}
