import ArgumentParser
import LiteboxCore

struct Question {
  let text: String
  let declined: String
  let unanswered: ServiceFailure
}

extension Terminal {
  func requireYes(to question: Question) async throws {
    switch await ask(question.text) {
    case true?: return
    case false?:
      note(question.declined)
      throw ExitCode.failure
    case nil:
      try Task.checkCancellation()
      throw question.unanswered
    }
  }
}
