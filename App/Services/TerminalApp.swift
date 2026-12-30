import AppKit
import LiteboxCore

enum TerminalApp {
  private static let location = URL(filePath: "/System/Applications/Utilities/Terminal.app")

  static func run(_ script: TerminalScript) async throws {
    let file = try script.write()
    do {
      _ = try await NSWorkspace.shared.open(
        [file], withApplicationAt: location, configuration: NSWorkspace.OpenConfiguration())
    } catch {
      try? FileManager.default.removeItem(at: file)
      throw EngineError.terminalNotOpened(reason: error.localizedDescription)
    }
  }
}
