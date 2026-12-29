import LiteboxCore
import SwiftUI

struct ProjectActions: View {
  let project: Project

  @Environment(ProjectStore.self) private var store
  @Environment(\.openURL) private var openURL

  var body: some View {
    HStack(spacing: Spacing.medium) {
      switch project.phase {
      case .off:
        MainButton(title: "Start", symbol: "play.fill") { store.start(project.id) }
      case .starting, .blocked:
        secondaryButton("Cancel", symbol: "xmark")
      case .running:
        openButton
        secondaryButton("Stop", symbol: "stop.fill")
      }
    }
  }

  @ViewBuilder
  private var openButton: some View {
    if let host = project.website?.host, let address = project.website?.addressFromMac {
      MainButton(title: "Open \(host)", symbol: "arrow.up.right") {
        URL(string: address).map { openURL($0) }
      }
    }
  }

  private func secondaryButton(_ title: LocalizedStringResource, symbol: String) -> some View {
    Button {
      store.stop(project.id)
    } label: {
      Label(title, systemImage: symbol)
        .padding(.horizontal, Spacing.small)
    }
    .buttonStyle(.glass)
    .buttonBorderShape(.capsule)
    .controlSize(.extraLarge)
  }
}

#Preview {
  ProjectActions(project: Project.samples[0])
    .environment(ProjectStore.sample)
    .padding()
}
