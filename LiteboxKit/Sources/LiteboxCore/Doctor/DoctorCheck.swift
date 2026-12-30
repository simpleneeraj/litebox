public struct DoctorCheck: Equatable, Sendable {
  public enum Subject: String, Sendable {
    case macOS
    case appleSilicon
    case containerTool
    case containerService
    case serviceNames
  }

  public enum Result: String, Sendable {
    case passed
    case warning
    case failed
    case notChecked
  }

  public let subject: Subject
  public let result: Result
  public let title: String
  public var reason: String?
  public var nextStep: String?

  static func passed(_ subject: Subject, _ title: String) -> DoctorCheck {
    DoctorCheck(subject: subject, result: .passed, title: title)
  }

  static func failed(_ subject: Subject, _ failure: ServiceFailure) -> DoctorCheck {
    DoctorCheck(
      subject: subject, result: .failed, title: failure.title,
      reason: failure.lastLines.isEmpty ? nil : failure.lastLines.joined(separator: "\n"),
      nextStep: failure.nextStep)
  }

  static func notChecked(_ subject: Subject, _ title: String, nextStep: String) -> DoctorCheck {
    DoctorCheck(
      subject: subject, result: .notChecked, title: title,
      reason: "Something it needs is missing.", nextStep: nextStep)
  }
}
