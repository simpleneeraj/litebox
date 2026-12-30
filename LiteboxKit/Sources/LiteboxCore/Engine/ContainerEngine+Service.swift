import Foundation

extension ContainerEngine {
  private static let usualStart = 30
  private static let firstStart = 900
  private static let notRegistered = "not registered with launchd"
  private static let statusCheck = Duration.seconds(10)

  public func status() async -> EngineStatus {
    do {
      let version = EngineRequirement.version(in: try await command.run(["--version"]))
      if let version, !EngineRequirement.accepts(version) { return .tooOld(version: version) }
      let answer = try await withTimeLimit(Self.statusCheck) {
        try await command.run(["system", "status"])
      }
      return answer == nil ? .unanswered(isFirstStart: !hasKernel) : .running
    } catch EngineError.notInstalled {
      return .missing
    } catch EngineError.commandFailed(_, let reason) where reason.contains(Self.notRegistered) {
      return .stopped(isFirstStart: !hasKernel)
    } catch {
      return .unanswered(isFirstStart: !hasKernel)
    }
  }

  public func startService(isFirstStart: Bool) async throws {
    let seconds = isFirstStart ? Self.firstStart : Self.usualStart
    let output = try await withTimeLimit(.seconds(seconds)) {
      try await command.run(
        ["system", "start", "--enable-kernel-install", "--timeout", String(Self.usualStart)])
    }
    if output == nil { throw EngineError.startTimedOut(.seconds(seconds)) }
  }

  private var hasKernel: Bool {
    let kernels = toolSupport.appending(path: "kernels")
    return (try? FileManager.default.contentsOfDirectory(atPath: kernels.path).isEmpty) == false
  }
}
