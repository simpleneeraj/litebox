import LiteboxCore
import SwiftUI

struct ServiceDetailView: View {
  let service: Service
  let project: Project

  @Environment(ProjectStore.self) private var store

  var body: some View {
    VStack(alignment: .leading, spacing: Spacing.large) {
      header
      VStack(alignment: .leading, spacing: Spacing.medium) {
        AddressRow(title: "From your Mac", systemImage: "laptopcomputer", address: service.addressFromMac)
        AddressRow(
          title: "From other services", systemImage: "shippingbox", address: service.addressFromServices)
      }
      if let megabytes = service.state.megabytes {
        MemoryMeter(megabytes: megabytes)
      }
      if let failure = service.state.failure {
        FailureNote(failure: failure) { store.downloadAnyway(in: project.id) }
      }
      Divider()
      LogView(service: service, project: project)
      actions
    }
    .padding(Spacing.large)
    .frame(maxHeight: .infinity, alignment: .top)
  }

  private var canRestart: Bool { service.state.isReady || service.state.failure != nil }

  private var header: some View {
    VStack(alignment: .leading, spacing: Spacing.hairline) {
      Label {
        Text(verbatim: service.name)
      } icon: {
        Image(systemName: service.kind.systemImage)
          .foregroundStyle(Color(.textSecondary))
      }
      .font(.title2.weight(.semibold))
      Text(verbatim: service.source.title)
        .foregroundStyle(Color(.textSecondary))
      if service.runsThroughRosetta {
        Text("Intel image, runs slower through Rosetta")
          .font(.callout)
          .foregroundStyle(Color(.textSecondary))
      }
    }
  }

  private var actions: some View {
    HStack(spacing: Spacing.medium) {
      TerminalButton(service: service, project: project)
      Button {
        store.restart(service.id, in: project.id)
      } label: {
        Label("Restart", systemImage: "arrow.clockwise")
          .frame(maxWidth: .infinity)
      }
      .disabled(!canRestart)
    }
    .controlSize(.large)
  }
}

#Preview {
  ServiceDetailView(service: Project.samples[0].services[0], project: Project.samples[0])
    .environment(ProjectStore.sample)
    .frame(width: Measure.details, height: 600)
}
