import LiteboxCore
import SwiftUI

struct FailureNote: View {
  let failure: ServiceFailure
  let onDownloadAnyway: () -> Void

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
        if failure.canDownloadAnyway {
          Button("Download Anyway", systemImage: "arrow.down.circle", action: onDownloadAnyway)
            .padding(.top, Spacing.small)
        }
      }
    }
    .accessibilityElement(children: .contain)
  }
}

#Preview {
  VStack(alignment: .leading, spacing: Spacing.large) {
    FailureNote(failure: .sample) {}
    FailureNote(failure: .fullDiskSample) {}
  }
  .padding()
  .frame(width: Measure.details)
}
