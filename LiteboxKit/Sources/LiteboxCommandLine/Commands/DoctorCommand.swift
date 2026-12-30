import ArgumentParser
import LiteboxCore

struct DoctorCommand: ProjectCommand {
  static let configuration = CommandConfiguration(
    commandName: "doctor", abstract: "Check this Mac, Apple's container tool and the network.",
    discussion: "Starts two small test containers for a moment, then removes everything it made.")

  @Flag(help: "Print JSON.") var json = false

  func perform(in context: CommandContext) async throws {
    if !json { context.terminal.note("Checking. This can take a minute.") }
    let checks = await Doctor(engine: context.engine, mac: context.mac).checks()
    try Task.checkCancellation()
    if json {
      context.terminal.output(try JSONText.document(DoctorReport(checks)))
    } else {
      for check in checks { context.terminal.output(check.text) }
    }
    if checks.contains(where: { $0.result == .failed }) { throw ExitCode.failure }
  }
}
