import ArgumentParser
import Foundation
import LiteboxCore

struct ProjectOptions: ParsableArguments {
  @Option(
    name: .shortAndLong, help: "The project's folder. Without it, the folder you are in.",
    completion: .directory)
  var project = "."

  func read() throws -> ComposeProject {
    try ComposeProject.read(URL(filePath: project, directoryHint: .isDirectory).path)
  }
}
