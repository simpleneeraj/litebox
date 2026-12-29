import Foundation
import LiteboxCore

extension Project {
  var summary: LocalizedStringResource {
    switch phase {
    case .off: "Off"
    case .starting(let ready): "\(ready) of \(services.count) ready"
    case .partlyRunning(let ready): "\(ready) of \(services.count) running"
    case .running: "\(services.count) running, \(megabytes.memoryText)"
    case .blocked: "Needs attention"
    }
  }
}
