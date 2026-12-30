import Foundation
import LiteboxCore

extension Project {
  var summary: LocalizedStringResource {
    switch phase {
    case .off: "Off"
    case .starting(let ready): "\(ready) of \(services.count) ready"
    case .partlyRunning(let ready): "\(ready) of \(services.count) running"
    case .running: runningSummary
    case .blocked: "Needs attention"
    }
  }

  private var runningSummary: LocalizedStringResource {
    guard let megabytes else { return "\(services.count) running" }
    return "\(services.count) running, \(megabytes.memoryText)"
  }
}
