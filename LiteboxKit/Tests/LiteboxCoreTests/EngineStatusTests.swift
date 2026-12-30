import Foundation
import Testing

@testable import LiteboxCore

struct EngineStatusTests {
  private let off = "echo 'apiserver is not running and not registered with launchd'; exit 1"

  private func status(version: String, answer: String, hasKernel: Bool = true) async throws -> EngineStatus {
    let folder = URL.temporaryDirectory.appending(path: UUID().uuidString)
    defer { try? FileManager.default.removeItem(at: folder) }
    let kernels = folder.appending(path: "kernels")
    try FileManager.default.createDirectory(at: kernels, withIntermediateDirectories: true)
    if hasKernel { try Data().write(to: kernels.appending(path: "vmlinux")) }
    let tool = folder.appending(path: "container")
    try """
    #!/bin/sh
    if [ "$1" = "--version" ]; then echo "container CLI version \(version) (build: release)"; exit 0; fi
    \(answer)
    """.write(to: tool, atomically: true, encoding: .utf8)
    try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: tool.path)
    return await ContainerEngine(command: ContainerCommand(executable: tool), toolSupport: folder).status()
  }

  @Test func readsTheStateOfTheTool() async throws {
    #expect(try await status(version: "1.8.0", answer: "exit 0") == .running)
    #expect(try await status(version: "1.8.0", answer: off) == .stopped(isFirstStart: false))
    #expect(
      try await status(version: "1.8.0", answer: off, hasKernel: false) == .stopped(isFirstStart: true))
    #expect(try await status(version: "0.9.0", answer: "exit 0") == .tooOld(version: "0.9.0"))
  }

  @Test(arguments: ["echo 'apiserver is not running'; exit 1", "echo 'Error: busy' >&2; exit 1"])
  func aFailedCheckDoesNotMeanOff(answer: String) async throws {
    #expect(try await status(version: "1.8.0", answer: answer) == .unanswered(isFirstStart: false))
  }

  @Test func aToolThatIsNotThereIsMissing() async {
    let command = ContainerCommand(executable: URL(filePath: "/nowhere/container"))
    #expect(await ContainerEngine(command: command).status() == .missing)
  }

  @Test func workThatTakesTooLongGivesNothing() async throws {
    let slow: Void? = try await withTimeLimit(.milliseconds(20)) { try await Task.sleep(for: .seconds(5)) }
    #expect(slow == nil)
    #expect(try await withTimeLimit(.seconds(5)) { 1 } == 1)
  }
}
