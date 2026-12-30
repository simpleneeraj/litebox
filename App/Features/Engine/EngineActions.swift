import LiteboxCore
import SwiftUI

struct EngineActions: View {
  let phase: EnginePhase

  @Environment(ProjectStore.self) private var store
  @Environment(\.openURL) private var openURL

  var body: some View {
    HStack(spacing: Spacing.medium) {
      switch phase {
      case .missing:
        MainButton(title: "Get the Installer", systemImage: "arrow.down.circle", action: openInstaller)
        secondButton("Check Again", action: store.prepareEngine)
      case .tooOld:
        MainButton(title: "Get the Update", systemImage: "arrow.down.circle", action: openInstaller)
        secondButton("Check Again", action: store.prepareEngine)
      case .checking, .ready, .starting:
        secondButton("Cancel", action: store.cancelEngineStart)
          .keyboardShortcut(.cancelAction)
      case .stopped:
        MainButton(title: "Start", systemImage: "play.fill", action: store.prepareEngine)
      case .failed(let reason):
        MainButton(title: "Try Again", systemImage: "arrow.clockwise", action: store.prepareEngine)
        secondButton("Copy Details") { Clipboard.copy(reason) }
      }
    }
  }

  private func secondButton(_ title: LocalizedStringResource, action: @escaping () -> Void) -> some View {
    Button(title, action: action)
      .buttonStyle(.glass)
      .buttonBorderShape(.capsule)
      .controlSize(.extraLarge)
  }

  private func openInstaller() {
    guard let address = URL(string: EngineRequirement.installerAddress) else { return }
    openURL(address)
  }
}

#Preview {
  EngineActions(phase: .missing)
    .environment(ProjectStore.sample)
    .padding()
}
