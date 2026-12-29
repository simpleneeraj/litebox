import LiteboxCore
import SwiftUI

struct ProjectView: View {
  let project: Project
  @Binding var selectedService: Service.ID?

  @FocusState private var isBackgroundFocused: Bool

  var body: some View {
    VStack(spacing: Spacing.extraLarge) {
      ServerStack(project: project, selectedService: $selectedService)
        .frame(maxHeight: .infinity)
      ProjectActions(project: project)
        .frame(minHeight: Measure.control)
    }
    .padding(Spacing.extraLarge)
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background { quietFirstFocus }
  }

  private var quietFirstFocus: some View {
    Color.clear
      .focusable()
      .focusEffectDisabled()
      .focused($isBackgroundFocused)
      .onAppear { isBackgroundFocused = true }
      .accessibilityHidden(true)
  }
}

#Preview {
  ProjectView(project: Project.samples[0], selectedService: .constant(nil))
    .environment(ProjectStore.sample)
}
