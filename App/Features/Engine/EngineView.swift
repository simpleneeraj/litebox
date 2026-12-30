import LiteboxCore
import SwiftUI

struct EngineView: View {
  let phase: EnginePhase

  var body: some View {
    VStack(spacing: Spacing.extraLarge) {
      EngineServer(phase: phase)
      words
      EngineActions(phase: phase)
        .frame(minHeight: Measure.control)
    }
    .padding(Spacing.extraLarge)
    .frame(maxWidth: .infinity, maxHeight: .infinity)
  }

  private var words: some View {
    VStack(spacing: Spacing.small) {
      Text(message.title)
        .font(.largeTitle.weight(.semibold))
        .accessibilityAddTraits(.isHeader)
      Text(message.text)
        .font(.title3)
        .foregroundStyle(Color(.textSecondary))
      if let note = message.note {
        Text(note)
          .foregroundStyle(noteColor)
          .textSelection(.enabled)
      }
    }
    .multilineTextAlignment(.center)
    .frame(maxWidth: Measure.message)
  }

  private var message: EngineMessage { EngineMessage(phase) }

  private var noteColor: Color {
    if case .failed = phase { return Color(.attentionText) }
    return Color(.textSecondary)
  }
}

#Preview("Missing") {
  EngineView(phase: .missing)
    .environment(ProjectStore.sample)
}

#Preview("Starting") {
  EngineView(phase: .starting(isFirstStart: true))
    .environment(ProjectStore.sample)
}

#Preview("Failed") {
  EngineView(phase: .failed(reason: "It didn’t answer within 30 seconds."))
    .environment(ProjectStore.sample)
}
