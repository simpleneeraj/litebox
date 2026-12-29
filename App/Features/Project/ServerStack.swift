import LiteboxCore
import SwiftUI

struct ServerStack: View {
  let project: Project
  @Binding var selectedService: Service.ID?

  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  var body: some View {
    GeometryReader { space in
      let step = step(fitting: space.size.height)
      ScrollView {
        servers(step: step)
          .frame(maxWidth: .infinity, minHeight: space.size.height)
      }
      .scrollBounceBehavior(.basedOnSize)
      .animation(reduceMotion ? nil : Motion.lift, value: isOpen)
    }
  }

  private func servers(step: CGFloat) -> some View {
    ZStack(alignment: .topLeading) {
      RackPosts()
        .frame(height: gapCount * step)
        .offset(y: ServerMeasure.topCentre.y)
        .zIndex(-gapCount - 1)
      ForEach(Array(project.services.reversed().enumerated()), id: \.element.id) { position, service in
        ServiceServer(service: service, isSelected: selectedService == service.id) {
          toggle(service)
        }
        .transaction(value: isOpen) { $0.animation = nil }
        .geometryGroup()
        .offset(y: CGFloat(position) * step)
        .zIndex(Double(-position))
      }
    }
    .frame(height: ServerMeasure.size.height + gapCount * step, alignment: .top)
  }

  private var isOpen: Bool { project.phase != .off }

  private var gapCount: CGFloat { CGFloat(max(project.services.count - 1, 0)) }

  private func step(fitting height: CGFloat) -> CGFloat {
    guard isOpen, gapCount > 0 else { return ServerMeasure.closedStep }
    let available = (height - ServerMeasure.size.height) / gapCount
    return min(max(available, ServerMeasure.closedStep), ServerMeasure.openStep)
  }

  private func toggle(_ service: Service) {
    selectedService = selectedService == service.id ? nil : service.id
  }
}

#Preview {
  ServerStack(project: Project.samples[0], selectedService: .constant(nil))
    .frame(width: 640, height: 620)
}
