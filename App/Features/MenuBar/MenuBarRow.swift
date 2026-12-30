import LiteboxCore
import SwiftUI

struct MenuBarRow: View {
  let project: Project

  @Environment(ProjectStore.self) private var store

  var body: some View {
    HStack(spacing: Spacing.medium) {
      Image(systemName: isOff ? "square.stack.3d.up" : "square.stack.3d.up.fill")
        .font(.title2)
        .foregroundStyle(isOff ? .secondary : .primary)
        .frame(width: Measure.symbolColumn)
        .accessibilityHidden(true)
      VStack(alignment: .leading, spacing: Spacing.hairline) {
        Text(verbatim: project.name)
          .font(.headline)
        Text(project.summary)
          .font(.callout)
          .foregroundStyle(Color(.textSecondary))
      }
      .accessibilityElement(children: .combine)
      Spacer()
      toggleButton
        .labelStyle(.iconOnly)
        .buttonStyle(.glass)
        .buttonBorderShape(.circle)
        .controlSize(.large)
    }
    .padding(Spacing.small)
  }

  private var isOff: Bool { project.phase == .off }

  private var startHint: Text {
    store.enginePhase.blocksProjects
      ? Text("Apple’s container tool isn’t ready. Open \(Product.name) to see what to do.")
      : Text("Start \(project.name)")
  }

  @ViewBuilder
  private var toggleButton: some View {
    if isOff {
      Button("Start \(project.name)", systemImage: "play.fill") { store.start(project.id) }
        .disabled(!store.enginePhase.allowsStart(of: project))
        .help(startHint)
    } else {
      Button("Stop \(project.name)", systemImage: "stop.fill") { store.stop(project.id) }
    }
  }
}

#Preview {
  MenuBarRow(project: Project.samples[0])
    .environment(ProjectStore.sample)
    .frame(width: Measure.menuBarPanel)
}
