import SwiftUI

struct ServerButtonStyle: ButtonStyle {
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  func makeBody(configuration: Configuration) -> some View {
    configuration.label
      .offset(y: configuration.isPressed ? Spacing.hairline : 0)
      .animation(reduceMotion ? nil : Motion.highlight, value: configuration.isPressed)
  }
}
