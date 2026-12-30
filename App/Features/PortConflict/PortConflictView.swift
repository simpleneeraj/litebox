import LiteboxCore
import SwiftUI

struct PortConflictView: View {
  let conflict: PortConflict
  let serviceName: String
  let onFix: (PortFix) -> Void

  @State private var chosenFix = PortFix.useFreePort

  var body: some View {
    VStack(alignment: .leading, spacing: Spacing.large) {
      VStack(alignment: .leading, spacing: Spacing.small) {
        Image(systemName: "exclamationmark.triangle.fill")
          .font(.title)
          .foregroundStyle(Color(.attentionText))
          .accessibilityHidden(true)
        Text("Port \(plain(conflict.port)) is taken")
          .font(.title2.weight(.semibold))
        Text(reason)
          .foregroundStyle(Color(.textSecondary))
      }
      Picker("How to fix it", selection: $chosenFix) {
        ForEach(PortFix.allCases, id: \.self) { fix in
          option(fix)
        }
      }
      .pickerStyle(.radioGroup)
      .labelsHidden()
      MainButton(title: "Continue", systemImage: "play.fill") { onFix(chosenFix) }
        .keyboardShortcut(.defaultAction)
    }
    .padding(Spacing.large)
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
  }

  private var reason: LocalizedStringResource {
    guard let owner = conflict.owner else {
      return "Another program is using it, so \(serviceName) can’t start."
    }
    return
      "\(owner.program) (process \(plain(owner.processID))) is using it, so \(serviceName) can’t start."
  }

  private func option(_ fix: PortFix) -> some View {
    VStack(alignment: .leading, spacing: Spacing.hairline) {
      Text(title(of: fix))
        .fontWeight(.medium)
      Text(explanation(of: fix))
        .font(.callout)
        .foregroundStyle(Color(.textSecondary))
    }
    .padding(.vertical, Spacing.small)
  }

  private func title(of fix: PortFix) -> LocalizedStringResource {
    switch fix {
    case .useFreePort: "Use \(plain(conflict.freePort)) for this project"
    case .keepClosed: "Don’t open a port on my Mac"
    case .tryAgain: "I’ve closed the other program"
    }
  }

  private func explanation(of fix: PortFix) -> LocalizedStringResource {
    switch fix {
    case .useFreePort: "Other services still find it at the same address."
    case .keepClosed: "Other services can reach it. Your Mac can’t."
    case .tryAgain: "Tries port \(plain(conflict.port)) once more."
    }
  }

  private func plain(_ number: Int) -> String {
    number.formatted(.number.grouping(.never))
  }
}

#Preview {
  PortConflictView(conflict: .sample, serviceName: "db") { _ in }
    .frame(width: Measure.details, height: 600)
}
