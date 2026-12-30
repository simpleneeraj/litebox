@MainActor
public final class ProjectTasks {
  public typealias Work = @MainActor () async -> ProjectRunner?

  private var tasks: [Project.ID: Task<Void, Never>] = [:]
  private var signals: [Project.ID: AsyncStream<Void>.Continuation] = [:]
  private var unfinishedChanges: [Project.ID: Int] = [:]

  public init() {}

  public func hasTask(for id: Project.ID) -> Bool {
    tasks[id] != nil
  }

  public func isChanging(_ id: Project.ID) -> Bool {
    unfinishedChanges[id, default: 0] > 0
  }

  public func change(_ id: Project.ID, _ work: @escaping Work) {
    unfinishedChanges[id, default: 0] += 1
    replaceTask(of: id) {
      defer { self.unfinishedChanges[id, default: 0] -= 1 }
      return await work()
    }
  }

  public func follow(_ id: Project.ID, with runner: @escaping Work) {
    replaceTask(of: id, with: runner)
  }

  public func lookAgain(at id: Project.ID) {
    signals[id]?.yield()
  }

  private func replaceTask(of id: Project.ID, with work: @escaping Work) {
    let previous = tasks[id]
    previous?.cancel()
    tasks[id] = Task {
      await previous?.value
      guard let runner = await work(), !Task.isCancelled else { return }
      let (changes, signal) = AsyncStream.makeStream(of: Void.self, bufferingPolicy: .bufferingNewest(1))
      signals[id] = signal
      await runner.follow(changes)
    }
  }
}
