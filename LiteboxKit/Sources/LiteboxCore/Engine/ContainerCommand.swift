import Foundation

public struct ContainerCommand: Sendable {
  private let executable: URL
  private let newline = UInt8(ascii: "\n")

  public init(executable: URL = URL(filePath: "/usr/local/bin/container")) {
    self.executable = executable
  }

  public func run(_ arguments: [String]) async throws -> String {
    let output = Pipe()
    let errors = Pipe()
    let (exits, exit) = AsyncStream.makeStream(of: Int32.self)
    let process = try launch(arguments, output: output, errors: errors) { status in
      exit.yield(status)
      exit.finish()
    }
    return try await withTaskCancellationHandler {
      async let outputText = output.text
      async let errorText = errors.text
      let (result, reason) = await (outputText, errorText)
      let status = await exits.first { _ in true }
      try Task.checkCancellation()
      guard status == 0 else {
        throw EngineError.commandFailed(command: arguments.first ?? "", reason: Self.reason(in: reason))
      }
      return result
    } onCancel: {
      process.terminate()
    }
  }

  func runToTheEnd(_ arguments: [String]) async throws {
    _ = try await Task { try await run(arguments) }.value
  }

  public func lines(_ arguments: [String]) -> AsyncStream<String> {
    AsyncStream { continuation in
      let output = Pipe()
      guard let process = try? launch(arguments, output: output, errors: output) else {
        continuation.finish()
        return
      }
      let reading = Task {
        var unfinished = Data()
        for await chunk in output.chunks {
          var lines = (unfinished + chunk).split(separator: newline, omittingEmptySubsequences: false)
          unfinished = Data(lines.removeLast())
          for line in lines {
            continuation.yield(String(decoding: line, as: UTF8.self))
          }
        }
        if !unfinished.isEmpty {
          continuation.yield(String(decoding: unfinished, as: UTF8.self))
        }
        continuation.finish()
      }
      continuation.onTermination = { _ in
        reading.cancel()
        process.terminate()
      }
    }
  }

  static func reason(in errorText: String) -> String {
    let start = errorText.range(of: "Error: ")?.upperBound ?? errorText.startIndex
    return errorText[start...].trimmingCharacters(in: .whitespacesAndNewlines)
  }

  private func launch(
    _ arguments: [String], output: Pipe, errors: Pipe,
    onExit: @escaping @Sendable (Int32) -> Void = { _ in }
  ) throws -> Process {
    guard FileManager.default.isExecutableFile(atPath: executable.path) else {
      throw EngineError.notInstalled
    }
    let process = Process()
    process.executableURL = executable
    process.arguments = arguments
    process.standardInput = FileHandle.nullDevice
    process.standardOutput = output
    process.standardError = errors
    process.terminationHandler = { onExit($0.terminationStatus) }
    try process.run()
    return process
  }
}
