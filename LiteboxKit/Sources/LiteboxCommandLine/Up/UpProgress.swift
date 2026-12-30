import LiteboxCore

actor UpProgress {
  private let note: @Sendable (String) -> Void
  private let secrets: Secrets
  private var lastProblem: ServiceFailure?

  init(project: Project, note: @escaping @Sendable (String) -> Void) {
    self.note = note
    secrets = Secrets(project)
  }

  func show(_ service: Service) {
    switch service.state {
    case .starting: note("Starting \(service.name)")
    case .running: note("\(service.name) is ready")
    case .finished: note("\(service.name) has finished")
    case .off: note("\(service.name) was stopped")
    case .waiting: break
    case .blocked, .failed: showProblem(of: service)
    }
  }

  private func showProblem(of service: Service) {
    guard let problem = service.problem, problem != lastProblem else { return }
    lastProblem = problem
    note(secrets.hide(in: problem.text))
  }
}
