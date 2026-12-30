import ArgumentParser
import LiteboxCore

protocol ProjectCommand: AsyncParsableCommand, Sendable {
  func perform(in context: CommandContext) async throws
}

extension ProjectCommand {
  func run() async throws {
    do {
      try await Interruption.cancelling { try await perform(in: CommandContext()) }
    } catch let exit as ExitCode {
      throw exit
    } catch is CancellationError {
      throw ExitCode.interrupted
    } catch {
      throw CommandError(error)
    }
  }
}

extension ExitCode {
  static let interrupted = ExitCode(130)
}
