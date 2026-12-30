import ArgumentParser

@main
struct LiteboxCommand: AsyncParsableCommand {
  static let configuration = CommandConfiguration(
    commandName: "litebox",
    abstract: "Run a project's containers with Apple's container tool.",
    subcommands: [
      UpCommand.self, DownCommand.self, StatusCommand.self, LogsCommand.self, ShellCommandLine.self,
      OpenCommand.self, DoctorCommand.self,
    ])
}
