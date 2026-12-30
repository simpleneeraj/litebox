extension ProjectRunner {
  private static let looksAfterAChange = 2

  public func follow(_ changes: AsyncStream<Void>) async {
    await catchUp()
    for await _ in changes { await catchUp() }
    measuring?.cancel()
  }

  private func catchUp() async {
    measuring?.cancel()
    var looks = 0
    while !Task.isCancelled {
      await look()
      looks += 1
      if looks >= Self.looksAfterAChange, !isAnythingUnsettled { break }
      try? await Task.sleep(for: pace.readyCheck)
    }
    measuring = Task { await measure() }
  }

  private func measure() async {
    guard let measured = try? await engine.measured(project) else { return }
    for service in measured.services where service.state.isRunning {
      guard project.service(service.id)?.state.isRunning == true else { continue }
      await set(service.state, for: service)
    }
  }

  private var isAnythingUnsettled: Bool {
    isWaitingForLock || project.services.contains { $0.state == .starting }
  }

  private func look() async {
    isWaitingForLock = false
    guard let found = try? await engine.restored(project) else { return await turnOffWithTheEngine() }
    for service in found.services {
      if service.state != .waiting { firstSeenStarting[service.id] = nil }
      await adopt(service)
    }
  }

  private func turnOffWithTheEngine() async {
    guard case .stopped = await engine.status() else { return }
    for service in project.services where service.state != .off {
      await set(.off, for: service)
    }
  }

  private func adopt(_ found: Service) async {
    guard let known = project.service(found.id) else { return }
    switch found.state {
    case .off: await settleStopped(known)
    case .waiting: await showStarting(found, known: known)
    case .failed where known.state.isProblem: break
    default:
      if known.state.failure?.lifetime != .whileRunning {
        await replace(with: found.keepingMemory(of: known))
      }
    }
  }

  private func settleStopped(_ service: Service) async {
    switch service.state {
    case .off: break
    case .starting, .running: await restartIfStopped(service)
    case .waiting where hasWhatItNeeds(service): await set(.off, for: service)
    case .failed(let failure) where failure.lifetime == .whileOff: break
    case .waiting, .finished, .blocked, .failed:
      if (try? await engine.condition(of: service, in: project)) == .turnedOff {
        await set(.off, for: service)
      }
    }
  }

  private func showStarting(_ found: Service, known: Service) async {
    guard !known.state.isRunning, !known.state.isProblem else { return }
    let firstSeen = firstSeenStarting[found.id] ?? .now
    firstSeenStarting[found.id] = firstSeen
    var service = found
    service.state = .starting
    if firstSeen.duration(to: .now) >= readyCheck.longestWait(for: found) {
      service.state = await stateAfterTheLongestWait(of: found)
    }
    await replace(with: service)
  }

  private func stateAfterTheLongestWait(of service: Service) async -> ServiceState {
    guard readyCheck.needsProof(service) else { return .running(megabytes: nil) }
    return .failed(.notReady(service, lastLines: await lastLines(of: service)))
  }
}

extension Service {
  fileprivate func keepingMemory(of known: Service) -> Service {
    guard state.isRunning, known.state.isRunning else { return self }
    var service = self
    service.state = known.state
    return service
  }
}
