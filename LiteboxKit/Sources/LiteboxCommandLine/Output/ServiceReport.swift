import LiteboxCore

struct ServiceReport: Encodable {
  let name: String
  let state: String
  let address: String?
  let addressFromServices: String?
  let memoryMegabytes: Int?
  let runsThroughRosetta: Bool
  let problem: ProblemReport?

  init(_ service: Service, hiding secrets: Secrets) {
    name = service.name
    state = service.state.code
    address = service.addressFromMac
    addressFromServices = service.addressFromServices
    memoryMegabytes = service.state.megabytes
    runsThroughRosetta = service.runsThroughRosetta
    problem = service.problem.map { ProblemReport($0, hiding: secrets) }
  }
}

struct ProblemReport: Encodable {
  let title: String
  let details: [String]
  let nextStep: String

  init(_ failure: ServiceFailure, hiding secrets: Secrets) {
    title = secrets.hide(in: failure.title)
    details = failure.lastLines.map(secrets.hide)
    nextStep = secrets.hide(in: failure.nextStep)
  }
}

extension Service {
  var problem: ServiceFailure? {
    guard case .blocked(let conflict) = state else { return state.failure?.withCommands }
    return conflict.failure(of: self)
  }
}

extension ServiceState {
  var code: String {
    switch self {
    case .off: "off"
    case .waiting: "waiting"
    case .starting: "starting"
    case .running: "running"
    case .finished: "finished"
    case .blocked: "blocked"
    case .failed: "failed"
    }
  }
}
