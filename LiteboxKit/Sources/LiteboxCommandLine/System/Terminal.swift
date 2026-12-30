import Foundation

struct Terminal: Sendable {
  var output: @Sendable (String) -> Void = { Self.write($0 + "\n", to: .standardOutput) }
  var note: @Sendable (String) -> Void = { Self.write($0 + "\n", to: .standardError) }
  var ask: @Sendable (String) async -> Bool? = { await Self.answer(to: $0) }
  var canAttachShell = isatty(STDIN_FILENO) == 1 && isatty(STDOUT_FILENO) == 1

  private static func answer(to question: String) async -> Bool? {
    guard isatty(STDIN_FILENO) == 1, isatty(STDERR_FILENO) == 1 else { return nil }
    write("\(question) [y/N] ", to: .standardError)
    for await typed in typedLines {
      return ["y", "yes"].contains(typed.trimmingCharacters(in: .whitespacesAndNewlines).lowercased())
    }
    return nil
  }

  private static var typedLines: AsyncStream<String> {
    AsyncStream { continuation in
      FileHandle.standardInput.readabilityHandler = {
        continuation.yield(String(decoding: $0.availableData, as: UTF8.self))
      }
      continuation.onTermination = { _ in FileHandle.standardInput.readabilityHandler = nil }
    }
  }

  private static func write(_ text: String, to file: FileHandle) {
    try? file.write(contentsOf: Data(text.utf8))
  }
}
