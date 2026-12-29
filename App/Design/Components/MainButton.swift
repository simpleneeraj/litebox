import SwiftUI

struct MainButton: View {
  let title: LocalizedStringResource
  let symbol: String
  let action: () -> Void

  @Environment(\.appearsActive) private var appearsActive

  var body: some View {
    Button(action: action) {
      Label(title, systemImage: symbol)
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
  MainButton(title: "Start", symbol: "play.fill") {}
    .padding()
}
