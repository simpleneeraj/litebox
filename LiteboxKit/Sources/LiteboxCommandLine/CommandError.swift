import Foundation
import LiteboxCore

struct CommandError: LocalizedError {
  let failure: ServiceFailure

  init(_ error: any Error) {
    failure = .engine(error)
  }

  var errorDescription: String? { failure.text }
}

extension ServiceFailure {
  var text: String {
    ([title] + (lastLines + [nextStep]).map { "  \($0)" }).joined(separator: "\n")
  }

  init(_ title: String, why: String, nextStep: String) {
    self.init(title: title, nextStep: nextStep, lastLines: [why])
  }
}
