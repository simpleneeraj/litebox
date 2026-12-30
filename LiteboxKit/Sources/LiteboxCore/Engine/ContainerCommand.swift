import Foundation

public struct ContainerCommand: Sendable {
  private let executable: URL
  private let patience: Duration
  private let newline = UInt8(ascii: "\n")
  private let carriageReturn = UInt8(ascii: "\r")

  public init(
    executable: URL = URL(filePath: "/usr/local/bin/container"), patience: Duration = .seconds(5)
  ) {
    self.executable = executable
    self.patience = patience
  }

  var program: String { executable.path }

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
      let status = await Task { await exits.first { _ in true } }.value
      try Task.checkCancellation()
      guard status == 0 else {
        throw EngineError.commandFailed(
          command: arguments.first ?? "", reason: Self.reason(in: reason.isEmpty ? result : reason))
      }
      return result
    } onCancel: {
      end(process)
    }
  }

  private func end(_ process: Process) {
    process.terminate()
    Task {
      try? await Task.sleep(for: patience)
      if process.isRunning { kill(process.processIdentifier, SIGKILL) }
    }
  }

  func runToTheEnd(_ arguments: [String]) async throws {
    _ = try await Task { try await run(arguments) }.value
  }

  func lines(_ arguments: [String], hiding secrets: Secrets) -> AsyncStream<String> {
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
            let text = line.last == carriageReturn ? line.dropLast() : line
            continuation.yield(secrets.hide(in: String(decoding: text, as: UTF8.self)))
          }
        }
        if !unfinished.isEmpty {
          continuation.yield(secrets.hide(in: String(decoding: unfinished, as: UTF8.self)))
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
