import LiteboxCore
import SwiftUI

struct EngineServer: View {
  let phase: EnginePhase

  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @State private var isLampLit = false

  var body: some View {
    if phase == .missing {
      ServerPlaceholder()
    } else {
      ServerArt(kind: nil, light: light, isHighlighted: false)
        .task(id: phase.isStarting) { await blink() }
    }
  }

  private var light: ServerLight {
    switch phase {
    case .tooOld, .failed: .blocked
    case .starting where isLampLit: .running
    default: .off
    }
  }

  private func blink() async {
    isLampLit = phase.isStarting
    guard phase.isStarting, !reduceMotion else { return }
    while (try? await Task.sleep(for: Motion.lampBlink)) != nil {
      isLampLit.toggle()
    }
  }
}

#Preview {
  HStack {
    EngineServer(phase: .missing)
    EngineServer(phase: .starting(isFirstStart: false))
  }
  .padding()
}
