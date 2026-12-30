import Foundation

enum Interruption {
  private static let signals = [SIGINT, SIGTERM, SIGHUP]

  static func cancelling(_ work: @escaping @Sendable () async throws -> Void) async throws {
    signal(SIGPIPE, SIG_DFL)
    let task = Task { try await work() }
    let sources = signals.map { number in
      signal(number, SIG_IGN)
      let source = DispatchSource.makeSignalSource(signal: number)
      source.setEventHandler {
        signal(SIGINT, SIG_DFL)
        task.cancel()
      }
      source.resume()
      return source
    }
    defer { for source in sources { source.cancel() } }
    try await task.value
  }

  static func restoreDefaults() {
    for number in signals { signal(number, SIG_DFL) }
  }
}
