import SwiftUI

enum Motion {
  static let lift = Animation.spring(duration: 0.6, bounce: 0.18)
  static let highlight = Animation.easeOut(duration: 0.18)
  static let lampBlink = Duration.milliseconds(600)
}
