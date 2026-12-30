import Foundation

public struct TerminalScript: Equatable, Sendable {
  let text: String

  public init(_ command: ShellCommand) throws {
    let words = [command.program] + command.arguments
    guard command.program.hasPrefix("/"), words.allSatisfy(Self.isSafe) else {
      throw EngineError.unsafeCommand
    }
    text = """
      #!/bin/sh
      /bin/rm -f -- "$0"
      /usr/bin/clear
      exec \(words.map(Self.quoted).joined(separator: " "))

      """
  }

  public func write(in folder: URL = .temporaryDirectory) throws -> URL {
    let file = folder.appending(path: "\(Product.name)-\(UUID().uuidString).command")
    guard
      FileManager.default.createFile(
        atPath: file.path, contents: Data(text.utf8), attributes: [.posixPermissions: 0o700])
    else { throw EngineError.scriptNotWritten }
    return file
  }

  private static func isSafe(_ word: String) -> Bool {
    word.unicodeScalars.allSatisfy { $0.properties.generalCategory != .control }
  }

  private static func quoted(_ word: String) -> String {
    "'\(word.replacing("'", with: #"'\''"#))'"
  }
}
