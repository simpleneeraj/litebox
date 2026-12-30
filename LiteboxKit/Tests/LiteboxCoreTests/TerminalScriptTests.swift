import Foundation
import Testing

@testable import LiteboxCore

struct TerminalScriptTests {
  private let oddWords = [
    "it's", "''", "a b", "$HOME", "$(touch /tmp/no)", "`id`", "\"", "\\", ";", "&&", "*", "~", "-n", "",
    "é 🐳",
  ]

  private func run(_ script: URL) throws -> String {
    let output = Pipe()
    let process = Process()
    process.executableURL = script
    process.environment = ["TERM": "dumb"]
    process.standardOutput = output
    try process.run()
    let data = output.fileHandleForReading.readDataToEndOfFile()
    process.waitUntilExit()
    return String(decoding: data, as: UTF8.self)
  }

  @Test func oddCharactersArriveUnchanged() throws {
    let command = ShellCommand(program: "/usr/bin/printf", arguments: ["<%s>"] + oddWords)
    let script = try TerminalScript(command).write()
    #expect(try run(script).hasSuffix(oddWords.map { "<\($0)>" }.joined()))
    #expect(!FileManager.default.fileExists(atPath: script.path))
  }

  @Test func onlyTheOwnerCanReadIt() throws {
    let script = try TerminalScript(ShellCommand(program: "/bin/echo", arguments: [])).write()
    defer { try? FileManager.default.removeItem(at: script) }
    let attributes = try FileManager.default.attributesOfItem(atPath: script.path)
    #expect(attributes[.posixPermissions] as? Int == 0o700)
  }

  @Test(arguments: ["a\nb", "a\rb", "a\0b", "\u{1B}[2J", "\u{7F}"])
  func controlCharactersAreRefused(word: String) {
    #expect(throws: EngineError.unsafeCommand) {
      try TerminalScript(ShellCommand(program: "/bin/echo", arguments: [word]))
    }
  }

  @Test(arguments: ["container", "", "-x", "exec\n/bin/sh"])
  func theProgramNeedsAFullPath(program: String) {
    #expect(throws: EngineError.unsafeCommand) {
      try TerminalScript(ShellCommand(program: program, arguments: []))
    }
  }

  @Test func saysWhyTerminalDidNotOpen() {
    let failure = ServiceFailure.engine(EngineError.terminalNotOpened(reason: "It is blocked."))
    #expect(failure.title == "Terminal didn’t open")
    #expect(failure.lastLines == ["It is blocked."])
  }

  @Test func saysWhenTheFileCannotBeSaved() throws {
    let script = try TerminalScript(ShellCommand(program: "/bin/echo", arguments: []))
    #expect(throws: EngineError.scriptNotWritten) { try script.write(in: URL(filePath: "/nowhere")) }
  }
}
