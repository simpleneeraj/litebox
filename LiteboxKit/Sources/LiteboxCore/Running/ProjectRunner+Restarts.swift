extension ProjectRunner {
  func shouldRestart(_ service: Service, exitCode: Int?) async -> Bool {
    let policy = service.settings.restart
    if exitCode == 0 && policy != .always {
      await set(.finished, for: service)
      return false
    }
    guard policy != .never else {
      let failure = ServiceFailure.stopped(
        service, exitCode: exitCode, lastLines: await lastLines(of: service))
      await set(.failed(failure), for: service)
      return false
    }
    guard histories[service.id, default: RestartHistory()].allowsRestart(afterStopAt: ContinuousClock.now)
    else {
      histories[service.id] = nil
      await set(.failed(.keepsStopping(service, lastLines: await lastLines(of: service))), for: service)
      return false
    }
    return true
  }
}
