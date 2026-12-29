import SwiftUI

struct AddressRow: View {
  let title: LocalizedStringResource
  let systemImage: String
  let address: String?

  var body: some View {
    HStack(spacing: Spacing.medium) {
      Image(systemName: systemImage)
        .foregroundStyle(Color(.textSecondary))
        .frame(width: Measure.symbolColumn)
        .accessibilityHidden(true)
      VStack(alignment: .leading, spacing: Spacing.hairline) {
        Text(title)
          .font(.callout)
          .foregroundStyle(Color(.textSecondary))
        value
      }
      Spacer()
      if let address {
        CopyButton(text: address)
      }
    }
  }

  @ViewBuilder
  private var value: some View {
    if let address {
      Text(verbatim: address)
        .monospaced()
        .textSelection(.enabled)
    } else {
      Text("No port opened")
    }
  }
}

#Preview {
  AddressRow(title: "From your Mac", systemImage: "laptopcomputer", address: "http://localhost:3000")
    .padding()
    .frame(width: Measure.details)
}
