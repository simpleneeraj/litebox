extension ContainerEngine {
  public func lastLines(
    _ count: Int, of service: Service, in project: Project
  ) async throws -> [String] {
    let id = ProjectNames(project).container(for: service.id)
    let text = try await command.run(["logs", "-n", String(count), id])
    return lines(in: Secrets(project).hide(in: text))
  }

  private func lines(in text: String) -> [String] {
    var lines = text.split(omittingEmptySubsequences: false) { ["\n", "\r\n"].contains($0) }
    if lines.last?.isEmpty == true { lines.removeLast() }
    return lines.map(String.init)
  }

  public func logs(of service: Service, in project: Project) -> AsyncStream<String> {
    let id = ProjectNames(project).container(for: service.id)
    let arguments = ["logs", "--follow", "-n", String(LogLimit.shownLines), id]
    return command.lines(arguments, hiding: Secrets(project))
  }
}
