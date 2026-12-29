import Foundation
import LiteboxCore

extension ServiceState {
  var title: LocalizedStringResource {
    switch self {
    case .off: "Off"
    case .waiting: "Waiting"
    case .starting: "Starting"
    case .running: "Running"
    case .blocked(let conflict): "Port \(conflict.port.formatted(.number.grouping(.never))) is taken"
    }
  }
}
