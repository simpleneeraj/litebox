import LiteboxCore
import SwiftUI

struct ServiceServer: View {
  let service: Service
  let isSelected: Bool
  let action: () -> Void

  @State private var isHovered = false

  var body: some View {
    Button(action: action) {
      HStack(alignment: .top, spacing: 0) {
        ServerArt(kind: service.kind, light: ServerLight(service.state), isHighlighted: isSelected)
        HStack(spacing: 0) {
          leader
          label
        }
        .frame(height: ServerMeasure.label.height)
        .padding(.top, ServerMeasure.labelCentre - ServerMeasure.label.height / 2)
      }
      .contentShape(.interaction, ServerOutline())
      .contentShape(.focusEffect, ServerLabelOutline())
    }
    .buttonStyle(ServerButtonStyle())
    .onHover { isHovered = $0 }
    .accessibilityLabel(Text(verbatim: service.name))
    .accessibilityValue(Text(service.state.title))
    .accessibilityAddTraits(isSelected ? .isSelected : [])
  }

  private var isEmphasized: Bool { isSelected || isHovered }

  private var leader: some View {
    Rectangle()
      .fill(isEmphasized ? Color(.selection) : Color(.serverEdge))
      .frame(width: ServerMeasure.leader, height: 1)
  }

  private var label: some View {
    HStack(spacing: Spacing.medium) {
      Image(systemName: service.kind.systemImage)
        .font(.title3)
        .frame(width: Measure.symbolColumn)
        .foregroundStyle(isEmphasized ? Color(.selection) : Color(.textSecondary))
      VStack(alignment: .leading, spacing: Spacing.hairline) {
        Text(verbatim: service.name)
          .font(.title3.weight(.semibold))
        note
          .font(.callout)
          .foregroundStyle(noteColor)
      }
      .lineLimit(1)
    }
    .padding(.horizontal, Spacing.medium)
    .frame(width: ServerMeasure.label.width, alignment: .leading)
  }

  @ViewBuilder
  private var note: some View {
    if service.state.isRunning, let host = service.host {
      Text(verbatim: host)
        .monospacedDigit()
    } else {
      Text(service.state.title)
    }
  }

  private var noteColor: Color {
    switch service.state {
    case .blocked, .failed: Color(.attentionText)
    default: Color(.textSecondary)
    }
  }
}

#Preview {
  ServiceServer(service: Project.samples[0].services[0], isSelected: true) {}
    .padding()
}
