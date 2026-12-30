import LiteboxCore
import SwiftUI

struct LogView: View {
  let service: Service
  let project: Project

  @Environment(ProjectStore.self) private var store
  @State private var lines: [LogLine] = []

  private static let keptLines = 500

  var body: some View {
    VStack(alignment: .leading, spacing: Spacing.small) {
      Label("Logs", systemImage: "text.alignleft")
        .font(.callout)
        .foregroundStyle(Color(.textSecondary))
      if lines.isEmpty {
        Text(emptyText)
          .foregroundStyle(Color(.textSecondary))
      } else {
        output
      }
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    .task(id: source) { await follow() }
  }

  private var emptyText: LocalizedStringResource {
    service.state.isRunning
      ? "\(service.name) hasn’t logged anything yet." : "Logs appear here when \(service.name) is running."
  }

  private var output: some View {
    ScrollView {
      LazyVStack(alignment: .leading, spacing: Spacing.small) {
        ForEach(lines) { line in
          Text(verbatim: line.text)
            .font(.callout.monospaced())
            .textSelection(.enabled)
        }
      }
      .frame(maxWidth: .infinity, alignment: .leading)
    }
    .defaultScrollAnchor(.bottom, for: .sizeChanges)
    .scrollEdgeEffectStyle(.soft, for: .top)
  }

  private var source: LogSource {
    LogSource(
      project: project.id, service: service.id, isRunning: service.state.isRunning,
      failure: service.state.failure)
  }

  private func follow() async {
    let lastLines = service.state.failure?.lastLines ?? []
    lines = lastLines.enumerated().map { LogLine(id: $0.offset, text: $0.element) }
    guard service.state.isRunning else { return }
    var number = 0
    for await text in store.logs(of: service, in: project) {
      lines.append(LogLine(id: number, text: text))
      lines.removeFirst(max(0, lines.count - Self.keptLines))
      number += 1
    }
  }
}

private struct LogLine: Identifiable {
  let id: Int
  let text: String
}

private struct LogSource: Equatable {
  let project: Project.ID
  let service: Service.ID
  let isRunning: Bool
  let failure: ServiceFailure?
}

#Preview {
  LogView(service: Project.samples[0].services[0], project: Project.samples[0])
    .environment(ProjectStore.sample)
    .padding()
}
