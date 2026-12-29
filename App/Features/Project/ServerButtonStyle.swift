import SwiftUI

struct ServerButtonStyle: ButtonStyle {
  func makeBody(configuration: Configuration) -> some View {
    configuration.label
      .offset(y: configuration.isPressed ? Spacing.hairline : 0)
      .animation(Motion.highlight, value: configuration.isPressed)
  }
}
