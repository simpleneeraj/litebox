extension ProjectRunner {
  func start(_ service: Service) async {
    await bringUp(service) { try await self.engine.start(service, in: $0) }
  }

  func restart(_ service: Service) async {
    await bringUp(service) { try await self.engine.restart(service, in: $0) }
  }

  private func bringUp(_ service: Service, with run: (Project) async throws -> Platform) async {
    await set(.starting, for: service)
    do {
      var isDone = false
      while !isDone {
        project.setPlatform(try await run(project), of: service.id)
        isDone = try await !needsAnotherStart(service, after: readyCheck.result(for: service, in: project))
      }
    } catch let conflict as PortConflict {
      await set(.blocked(conflict), for: service)
    } catch {
      await set(.failed(.engine(error)), for: service)
    }
  }

  private func needsAnotherStart(_ service: Service, after result: ReadyCheck.Result) async throws -> Bool {
    switch result {
    case .ready:
      await set(.running(megabytes: try await engine.megabytes(of: service, in: project)), for: service)
      return false
    case .notReady:
      await set(.failed(.notReady(service, lastLines: await lastLines(of: service))), for: service)
      return false
    case .stopped(let exitCode):
      guard await shouldRestart(service, exitCode: exitCode) else { return false }
      try await Task.sleep(for: pace.readyCheck)
      return true
    }
  }

  var readyCheck: ReadyCheck { ReadyCheck(engine: engine, pace: pace) }
}
