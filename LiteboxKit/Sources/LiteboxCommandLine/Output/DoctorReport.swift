import LiteboxCore

struct DoctorReport: Encodable {
  struct Check: Encodable {
    let subject: String
    let result: String
    let title: String
    let reason: String?
    let nextStep: String?
  }

  let checks: [Check]

  init(_ checks: [DoctorCheck]) {
    self.checks = checks.map {
      Check(
        subject: $0.subject.rawValue, result: $0.result.rawValue, title: $0.title, reason: $0.reason,
        nextStep: $0.nextStep)
    }
  }
}

extension DoctorCheck {
  var text: String {
    ["\(mark)  \(title)", reason, nextStep].compactMap(\.self).joined(separator: "\n   ")
  }

  private var mark: String {
    switch result {
    case .passed: "✓"
    case .warning: "!"
    case .failed: "✗"
    case .notChecked: "?"
    }
  }
}
