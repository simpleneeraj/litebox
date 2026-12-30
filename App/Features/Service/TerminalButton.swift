import LiteboxCore
import SwiftUI

struct TerminalButton: View {
  let service: Service
  let project: Project

  @Environment(ProjectStore.self) private var store
  @State private var failure: ServiceFailure?

  var body: some View {
    Button(action: openShell) {
      Label("Terminal", systemImage: "terminal")
        .frame(maxWidth: .infinity)
    }
    .disabled(!service.state.mayHaveRunningContainer)
    .help("Open a shell in \(service.name)")
    .alert(failure?.title ?? "", isPresented: isShowingFailure, presenting: failure) { _ in
      Button("OK", role: .cancel) {}
    } message: { failure in
      Text(verbatim: (failure.lastLines + [failure.nextStep]).joined(separator: "\n"))
    }
  }

  private var isShowingFailure: Binding<Bool> {
    Binding {
      failure != nil
    } set: { isShowing in
      if !isShowing { failure = nil }
    }
  }

  private func openShell() {
    Task {
      do {
        try await store.openShell(in: service, of: project)
      } catch {
        failure = .engine(error)
      }
    }
  }
}

#Preview {
  TerminalButton(service: Project.samples[0].services[0], project: Project.samples[0])
    .environment(ProjectStore.sample)
    .padding()
}
