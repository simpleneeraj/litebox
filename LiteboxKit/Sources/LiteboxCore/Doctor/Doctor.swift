public struct Doctor: Sendable {
  private static let fixTheOthers = "Fix the problem above, then run litebox doctor again."

  private let engine: any Engine
  private let mac: Mac

  public init(engine: any Engine, mac: Mac = .current) {
    self.engine = engine
    self.mac = mac
  }

  public func checks() async -> [DoctorCheck] {
    let status = await engine.status()
    let names = status == .running ? await serviceNames() : namesNotChecked
    return [macOS, appleSilicon, tool(status), service(status), names]
  }

  private var macOS: DoctorCheck {
    guard mac.isRecentEnough else {
      return DoctorCheck(
        subject: .macOS, result: .failed, title: "macOS \(mac.versionText) is too old",
        reason: "\(Product.name) needs macOS 26 or later.",
        nextStep: "Update macOS in System Settings, General, Software Update.")
    }
    guard mac.keepsProjectsConnected else {
      return DoctorCheck(
        subject: .macOS, result: .warning, title: "macOS \(mac.versionText) can cut off a running project",
        reason: "Starting several projects one after another can disconnect one of them. It is a macOS bug.",
        nextStep: "Update to macOS 27.3, or run one project at a time.")
    }
    return .passed(.macOS, "macOS \(mac.versionText) is recent enough")
  }

  private var appleSilicon: DoctorCheck {
    guard mac.isAppleSilicon else {
      return DoctorCheck(
        subject: .appleSilicon, result: .failed, title: "This Mac has an Intel processor",
        reason: "Apple’s container tool needs Apple silicon.",
        nextStep: "Use a Mac with an M1 chip or later.")
    }
    return .passed(.appleSilicon, "This Mac has Apple silicon")
  }

  private func tool(_ status: EngineStatus) -> DoctorCheck {
    switch status {
    case .missing, .tooOld: .failed(.containerTool, .engine(status.problem ?? .notInstalled))
    case .running, .stopped, .unanswered:
      .passed(.containerTool, "Apple’s container tool is installed and recent enough")
    }
  }

  private func service(_ status: EngineStatus) -> DoctorCheck {
    switch status {
    case .running: .passed(.containerService, "Apple’s container tool is running")
    case .stopped, .unanswered: .failed(.containerService, .engine(status.problem ?? .turnedOff))
    case .missing, .tooOld:
      .notChecked(
        .containerService, "Whether Apple’s container tool runs wasn’t checked", nextStep: Self.fixTheOthers)
    }
  }

  private var namesNotChecked: DoctorCheck {
    .notChecked(.serviceNames, "Service names weren’t checked", nextStep: Self.fixTheOthers)
  }

  private func serviceNames() async -> DoctorCheck {
    do {
      guard try await canStartATest() else {
        return DoctorCheck(
          subject: .serviceNames, result: .notChecked, title: "Service names weren’t checked",
          reason: "On this macOS version the test could disconnect containers that are running now.",
          nextStep:
            "Stop your projects, run container builder stop, then run litebox doctor again. Or update to macOS 27.3."
        )
      }
      try await engine.checkServiceNames()
      return .passed(.serviceNames, "Services can reach each other by name")
    } catch {
      return .failed(.serviceNames, .engine(error))
    }
  }

  private func canStartATest() async throws -> Bool {
    if mac.keepsProjectsConnected { return true }
    return try await !engine.hasRunningContainers()
  }
}
