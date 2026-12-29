import SwiftUI

struct MainButton: View {
  let title: LocalizedStringResource
  let systemImage: String
  let action: () -> Void

  @Environment(\.appearsActive) private var appearsActive

  var body: some View {
    Button(action: action) {
      Label(title, systemImage: systemImage)
        .fontWeight(.semibold)
        .foregroundStyle(appearsActive ? Color(.textOnPrimaryAction) : Color(.textSecondary))
        .padding(.horizontal, Spacing.small)
    }
    .buttonStyle(.glassProminent)
    .buttonBorderShape(.capsule)
    .controlSize(.extraLarge)
    .tint(Color(.primaryAction))
  }
}

#Preview {
  MainButton(title: "Start", systemImage: "play.fill") {}
    .padding()
}
