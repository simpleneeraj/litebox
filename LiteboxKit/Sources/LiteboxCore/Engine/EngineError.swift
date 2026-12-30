import Foundation

public enum EngineError: Error, Equatable {
  case notInstalled
  case tooOld(version: String)
  case turnedOff
  case notAnswering
  case didNotStart(reason: String)
  case startTimedOut(Duration)
  case projectBusy(String)
  case volumesChanged(project: String)
  case volumeInUse(container: String)
  case notRunning(service: String)
  case noShell(service: String)
  case unsafeCommand
  case scriptNotWritten
  case terminalNotOpened(reason: String)
  case namesDoNotWork
  case commandFailed(command: String, reason: String)
}

extension EngineError: LocalizedError {
  public var errorDescription: String? {
    switch self {
    case .notInstalled: "Apple’s container tool is missing"
    case .tooOld(let version): "Apple’s container tool \(version) is too old"
    case .turnedOff: "Apple’s container tool is off"
    case .notAnswering: "Apple’s container tool didn’t answer"
    case .startTimedOut, .didNotStart: "Apple’s container tool didn’t start"
    case .projectBusy(let project): "\(project) is already being changed"
    case .volumesChanged(let project): "The volumes of \(project) have changed"
    case .volumeInUse(let container): "\(container) uses one of these volumes"
    case .notRunning(let service): "\(service) isn’t running"
    case .noShell(let service): "\(service) has no shell"
    case .unsafeCommand, .scriptNotWritten: "The shell can’t be opened"
    case .terminalNotOpened: "Terminal didn’t open"
    case .namesDoNotWork: "Services can’t reach each other by name"
    case .commandFailed(let command, _): "container \(command) didn’t work"
    }
  }

  public var failureReason: String? {
    switch self {
    case .notInstalled: "\(Product.name) runs your services with it."
    case .tooOld: "\(Product.name) needs version \(EngineRequirement.oldestVersion) or later."
    case .turnedOff: "\(Product.name) runs your services with it."
    case .notAnswering: "It may be busy, so \(Product.name) can’t tell what is running."
    case .didNotStart(let reason): Secrets().hide(in: reason)
    case .startTimedOut(let limit):
      "It didn’t answer within \(limit.formatted(.units(allowed: [.minutes, .seconds], width: .wide)))."
    case .projectBusy: "Another \(Product.name) window or command is starting or stopping it."
    case .volumesChanged: "Some of them are gone or don’t belong to this project, so nothing was removed."
    case .volumeInUse: "It doesn’t belong to this project, so nothing was removed."
    case .notRunning: "This works only while the service runs."
    case .noShell: "Its image doesn’t include the program sh."
    case .unsafeCommand: "Its command has characters that aren’t safe to pass to Terminal."
    case .scriptNotWritten: "The small file that Terminal opens couldn’t be saved."
    case .terminalNotOpened(let reason): reason
    case .namesDoNotWork: "A small test service started, but another one couldn’t find it by its name."
    case .commandFailed(_, let reason): Secrets().hide(in: reason)
    }
  }

  public var recoverySuggestion: String? {
    switch self {
    case .notInstalled: "Install it from \(EngineRequirement.installerAddress), then try again."
    case .tooOld: "Install a newer version from \(EngineRequirement.installerAddress), then try again."
    case .turnedOff: "Run container system start in Terminal, then try again."
    case .notAnswering: "Wait a moment, then try again. If that doesn’t help, restart your Mac."
    case .startTimedOut, .didNotStart: "Try again. If that doesn’t help, restart your Mac."
    case .projectBusy: "Wait until it finishes, then try again."
    case .volumesChanged: "Look at the list again, then try again."
    case .volumeInUse: "Remove that container yourself if you no longer need it, then try again."
    case .notRunning: "Start the project, then try again."
    case .noShell: "Read its log instead, or use an image that includes a shell."
    case .unsafeCommand: "Give the service a plain name in the Compose file, then restart it."
    case .scriptNotWritten: "Free up some disk space, then try again."
    case .terminalNotOpened: "Open Terminal yourself. If that works, try again here."
    case .namesDoNotWork: "Run container system stop, then container system start in Terminal, and try again."
    case .commandFailed: "Run container system status in Terminal, then try again."
    }
  }
}
