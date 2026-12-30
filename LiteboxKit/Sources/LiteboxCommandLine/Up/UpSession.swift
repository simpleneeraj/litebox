import ArgumentParser
import LiteboxCore

struct UpSession {
  let runner: ProjectRunner
  let project: Project
  let context: CommandContext

  private var note: @Sendable (String) -> Void { context.terminal.note }

  func finish(isDetached: Bool, isJSON: Bool) async throws {
    if Task.isCancelled { try await stop() }
    try report(isJSON: isJSON)
    if isDetached {
      try await leave()
    } else {
      try await stayOpen()
    }
  }

  private func report(isJSON: Bool) throws {
    if isJSON {
      context.terminal.output(try JSONText.document(ProjectReport(project)))
    } else {
      let addresses = project.services.filter(\.state.isRunning).compactMap { service in
        service.addressFromMac.map { [service.name, $0] }
      }
      if !addresses.isEmpty { context.terminal.output(TextTable(rows: addresses).text) }
    }
    for service in project.services where service.state == .waiting {
      note(
        "\(service.name) wasn’t started, because it needs \(service.settings.dependsOn.joined(separator: ", "))."
      )
    }
  }

  private func leave() async throws {
    guard project.phase == .running else {
      await noteLeftRunning()
      throw ExitCode.failure
    }
    note(
      "\(project.name) is running. Services that crash restart only while litebox up or the app is open. "
        + "Run litebox down to stop it.")
  }

  @discardableResult
  private func noteLeftRunning() async -> Bool {
    let names = (try? await context.engine.runningServices(of: project)) ?? []
    guard !names.isEmpty else { return false }
    note(
      "Still running: \(names.joined(separator: ", ")). After a crash they restart only while the app is open. "
        + "Run litebox down to stop them.")
    return true
  }

  private func stayOpen() async throws {
    if project.services.contains(where: \.state.isRunning) {
      note(
        "\(project.name) runs while this stays open, and services that crash are restarted. "
          + "Press Ctrl-C to stop it. Its data is kept.")
    }
    let last = await runner.watch()
    if Task.isCancelled { try await stop() }
    if await !noteLeftRunning() { note("Nothing in \(project.name) is running any more.") }
    if last.phase == .blocked { throw ExitCode.failure }
  }

  private func stop() async throws {
    note("Stopping \(project.name). Press Ctrl-C again to leave without waiting.")
    let (engine, project) = (context.engine, project)
    try await Task { try await engine.stop(project) }.value
    note("Stopped. Its data is kept.")
    throw ExitCode.interrupted
  }
}
