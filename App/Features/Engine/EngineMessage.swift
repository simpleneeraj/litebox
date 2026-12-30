import LiteboxCore
import SwiftUI

struct EngineMessage {
  let title: LocalizedStringResource
  let text: LocalizedStringResource
  var note: LocalizedStringResource?

  init(_ phase: EnginePhase) {
    switch phase {
    case .missing:
      title = "\(Product.name) needs Apple’s container tool"
      text = "It’s free and runs your services on this Mac. Install it, then come back here."
      note = "\(Product.name) checks again when you return."
    case .tooOld(let version):
      title = "Update Apple’s container tool"
      text =
        "You have version \(version). \(Product.name) needs version \(EngineRequirement.oldestVersion) or later."
      note = "\(Product.name) checks again when you return."
    case .checking, .ready, .starting(isFirstStart: false):
      title = "Starting Apple’s container tool"
      text = "This usually takes a few seconds."
    case .starting(isFirstStart: true):
      title = "Starting Apple’s container tool"
      text = "The first start can take a few minutes, because it downloads a Linux kernel."
    case .stopped:
      title = "Apple’s container tool is off"
      text = "\(Product.name) needs it to run your services."
    case .failed(let reason):
      title = "Apple’s container tool didn’t start"
      text = "Try again. If that doesn’t help, restart your Mac."
      note = "\(reason)"
    }
  }
}
