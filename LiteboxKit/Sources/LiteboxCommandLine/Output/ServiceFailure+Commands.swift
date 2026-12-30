import LiteboxCore

extension ServiceFailure {
  var withCommands: ServiceFailure {
    guard let command else { return self }
    return ServiceFailure(title: title, nextStep: "\(nextStep) \(command)", lastLines: lastLines)
  }

  private var command: String? {
    switch remedy {
    case .restart: "To restart the project, run litebox down, then litebox up."
    case .downloadAnyway: "To download it anyway, run litebox up --download-anyway."
    case nil: nil
    }
  }
}
