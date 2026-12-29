import Foundation

public enum EngineError: Error, Equatable {
  case notInstalled
  case commandFailed(command: String, reason: String)
  case stoppedAtOnce(service: String, lastLines: [String])
}

extension EngineError: LocalizedError {
  public var errorDescription: String? {
    switch self {
    case .notInstalled: "Apple’s container tool is missing"
    case .commandFailed(let command, _): "container \(command) didn’t work"
    case .stoppedAtOnce(let service, _): "\(service) stopped right after it started"
    }
  }

  public var failureReason: String? {
    switch self {
    case .notInstalled: "\(Product.name) runs your services with it."
    case .commandFailed(_, let reason): reason
    case .stoppedAtOnce(_, let lastLines): lastLines.joined(separator: "\n")
    }
  }

  public var recoverySuggestion: String? {
    switch self {
    case .notInstalled: "Install it from github.com/apple/container/releases, then try again."
    case .commandFailed: "Run container system status in Terminal, then try again."
    case .stoppedAtOnce: "Fix the problem shown in its log, then start the project again."
    }
  }
}
