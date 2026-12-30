import Foundation

@testable import LiteboxCore

final class FakeTool: Sendable {
  private let folder = URL.temporaryDirectory.appending(path: UUID().uuidString)

  init(_ answers: String) throws {
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    try """
    #!/bin/sh
    echo "$*" >> "\(folder.path)/calls"
    fail() { echo "Error: $1" >&2; exit 1; }
    case "$*" in
    \(answers)
    "list "*) echo "[]" ;;
    esac
    """.write(to: tool, atomically: true, encoding: .utf8)
    try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: tool.path)
  }

  deinit {
    try? FileManager.default.removeItem(at: folder)
  }

  var tool: URL { folder.appending(path: "container") }

  var calls: [String] {
    let text = try? String(contentsOf: folder.appending(path: "calls"), encoding: .utf8)
    return (text ?? "").split(separator: "\n").map(String.init)
  }

  func calls(startingWith start: String) -> [String] {
    calls.filter { $0.hasPrefix(start) }
  }

  func engine(freeBytes: Int64 = 100_000_000_000) -> ContainerEngine {
    ContainerEngine(
      command: ContainerCommand(executable: tool), support: folder.appending(path: "support"),
      toolSupport: folder, freeBytes: { freeBytes })
  }
}
