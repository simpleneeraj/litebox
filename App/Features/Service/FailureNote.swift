import LiteboxCore
import SwiftUI

struct FailureNote: View {
  let failure: ServiceFailure

  var body: some View {
    HStack(alignment: .firstTextBaseline, spacing: Spacing.medium) {
      Image(systemName: "exclamationmark.triangle.fill")
        .foregroundStyle(Color(.attentionText))
        .frame(width: Measure.symbolColumn)
        .accessibilityHidden(true)
      VStack(alignment: .leading, spacing: Spacing.hairline) {
        Text(verbatim: failure.title)
          .fontWeight(.medium)
        Text(verbatim: failure.nextStep)
          .font(.callout)
          .foregroundStyle(Color(.textSecondary))
      }
    }
    .accessibilityElement(children: .combine)
  }
}

#Preview {
  FailureNote(failure: .sample)
    .padding()
    .frame(width: Measure.details)
}
