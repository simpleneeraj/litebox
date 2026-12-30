import LiteboxCore

extension ProjectStore {
  func logs(of service: Service, in project: Project) -> AsyncStream<String> {
    engine.logs(of: service, in: project)
  }

  func prepareEngine() {
    engineTask?.cancel()
    engineTask = Task {
      await EngineSetup(engine: engine).prepare { await self.setEnginePhase($0) }
    }
  }

  func checkEngineOnReturn() {
    if enginePhase.isCheckedOnReturn { prepareEngine() }
  }

  func cancelEngineStart() {
    engineTask?.cancel()
    enginePhase = .stopped
  }

  func setEnginePhase(_ phase: EnginePhase) async {
    guard !Task.isCancelled else { return }
    let wasReady = enginePhase == .ready
    enginePhase = phase
    if phase == .ready, !wasReady { await loadRunningFolders() }
  }
}
