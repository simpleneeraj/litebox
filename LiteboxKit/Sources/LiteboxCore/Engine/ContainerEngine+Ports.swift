extension ContainerEngine {
  func checkPorts(of service: Service, in project: Project) async throws {
    guard !service.publishedPorts.isEmpty else { return }
    let check = PortCheck(
      project: project, listeners: try await listeners(), runningContainers: try await runningContainers())
    if let conflict = check.conflict(of: service) { throw conflict }
  }

  private func listeners() async throws -> [PortListener] {
    do {
      let fields = try await lsof.run(["+c", "0", "-nP", "-iTCP", "-iUDP", "-sTCP:LISTEN", "-FpcPn"])
      return PortListener.listeners(in: fields)
    } catch EngineError.commandFailed {
      return []
    }
  }
}
