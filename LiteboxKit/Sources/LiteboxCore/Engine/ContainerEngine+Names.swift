import Foundation

extension ContainerEngine {
  public func checkServiceNames() async throws {
    let folder = URL.temporaryDirectory.appending(path: UUID().uuidString)
    let tester = ContainerEngine(
      command: command, support: folder, toolSupport: toolSupport, freeBytes: freeBytes)
    let hadImage = try await hasImage(NameTest.image)
    let project = NameTest.project(in: folder)
    let result = await ProjectRunner(project: project, engine: tester) { _ in }.start()
    try await Task {
      try await tester.delete(project)
      try FileManager.default.removeItem(at: folder)
      if !hadImage { try await removeTestImage() }
    }.value
    try Task.checkCancellation()
    guard result.phase != .running else { return }
    throw problem(in: result)
  }

  private func removeTestImage() async throws {
    guard try await hasImage(NameTest.image) else { return }
    _ = try await command.run(["image", "delete", NameTest.image])
  }

  private func problem(in project: Project) -> any Error {
    guard let failure = project.services.lazy.compactMap(\.state.failure).first,
      failure != .notReady(NameTest.client, lastLines: failure.lastLines)
    else { return EngineError.namesDoNotWork }
    return failure
  }
}
