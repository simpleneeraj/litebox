import ArgumentParser
import Foundation
import Synchronization

@testable import LiteboxCommandLine
@testable import LiteboxCore
@testable import LiteboxTestSupport

final class CommandTester: Sendable {
  static let shop = """
    services:
      web:
        image: nginx
        ports: ["8080:80"]
        depends_on: [db]
      db:
        image: postgres
        environment: { POSTGRES_PASSWORD: tomato-42 }
    """

  let engine: FakeEngine
  let folder = URL.temporaryDirectory.appending(path: UUID().uuidString)
  private let answers: Mutex<[Bool]>
  private let printed = Mutex<[String]>([])
  private let notes = Mutex<[String]>([])
  private let questions = Mutex<[String]>([])
  private let opened = Mutex<[URL]>([])
  private let attached = Mutex<[ShellCommand]>([])

  init(_ compose: String = shop, answers: [Bool] = [], engine: FakeEngine = FakeEngine()) throws {
    self.engine = engine
    self.answers = Mutex(answers)
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    try compose.write(to: folder.appending(path: "compose.yaml"), atomically: true, encoding: .utf8)
  }

  deinit {
    try? FileManager.default.removeItem(at: folder)
  }

  var output: String { printed.withLock { $0.joined(separator: "\n") } }
  var noteText: String { notes.withLock { $0.joined(separator: "\n") } }
  var askedQuestions: [String] { questions.withLock { $0 } }
  var openedAddresses: [String] { opened.withLock { $0.map(\.absoluteString) } }
  var attachedShells: [ShellCommand] { attached.withLock { $0 } }

  func json() throws -> [String: Any] {
    try JSONSerialization.jsonObject(with: Data(output.utf8)) as? [String: Any] ?? [:]
  }

  func run(_ arguments: String...) async throws {
    let words = arguments + (arguments[0] == "doctor" ? [] : ["--project", folder.path])
    guard let command = try LiteboxCommand.parseAsRoot(words) as? any ProjectCommand else {
      throw ExitCode.validationFailure
    }
    try await command.perform(in: context)
  }

  private var context: CommandContext {
    var context = CommandContext(engine: engine)
    context.pace.readyCheck = .milliseconds(1)
    context.pace.crashCheck = .milliseconds(5)
    context.mac = Mac(
      version: OperatingSystemVersion(majorVersion: 27, minorVersion: 3, patchVersion: 0),
      isAppleSilicon: true)
    context.terminal.output = { [weak self] text in self?.printed.withLock { $0.append(text) } }
    context.terminal.note = { [weak self] text in self?.notes.withLock { $0.append(text) } }
    context.terminal.ask = { [weak self] question in
      self?.questions.withLock { $0.append(question) }
      return self?.answers.withLock { $0.isEmpty ? nil : $0.removeFirst() }
    }
    context.openInBrowser = { [weak self] address in
      self?.opened.withLock { $0.append(address) }
      return true
    }
    context.attach = { [weak self] shell in self?.attached.withLock { $0.append(shell) } }
    return context
  }
}
