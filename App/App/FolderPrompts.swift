import LiteboxCore
import SwiftUI

struct FolderPrompts: ViewModifier {
  private static let longestList = 8

  @Binding var isChoosingFolder: Bool
  @Binding var selectedProject: Project.ID?

  @Environment(ProjectStore.self) private var store

  func body(content: Content) -> some View {
    @Bindable var store = store
    content
      .fileImporter(isPresented: $isChoosingFolder, allowedContentTypes: [.folder]) { result in
        guard let folder = try? result.get() else { return }
        select(store.open(folder.path))
      }
      .alert(
        "\(Product.name) can’t use everything in this Compose file", isPresented: isAsking,
        presenting: store.unsupportedProject
      ) { compose in
        Button("Open Anyway") { select(store.accept(compose)) }
        Button("Cancel", role: .cancel) {}
      } message: { compose in
        Text("These settings will be left out:\n\(list(of: compose.unsupportedKeys))")
      }
      .alert(isPresented: isShowingFailure, error: store.openFailure?.error) { _ in
        Button("OK", role: .cancel) {}
        if let folder = store.openFailure?.folder, store.unreadableFolders.contains(folder) {
          Button("Remove from List", role: .destructive) { store.forget(folder) }
        }
      } message: { error in
        Text(
          verbatim: [error.failureReason, error.recoverySuggestion].compactMap(\.self)
            .joined(separator: "\n"))
      }
  }

  private var isAsking: Binding<Bool> {
    Binding {
      store.unsupportedProject != nil
    } set: { isShowing in
      if !isShowing { store.unsupportedProject = nil }
    }
  }

  private var isShowingFailure: Binding<Bool> {
    Binding {
      store.openFailure != nil
    } set: { isShowing in
      if !isShowing { store.openFailure = nil }
    }
  }

  private func select(_ id: Project.ID?) {
    if let id { selectedProject = id }
  }

  private func list(of keys: [UnsupportedKey]) -> String {
    let lines = keys.prefix(Self.longestList).map { String(localized: "\($0.name), line \($0.line)") }
    let hidden = keys.count - lines.count
    let rest = hidden > 0 ? [String(localized: "and \(hidden) more")] : []
    return (lines + rest).joined(separator: "\n")
  }
}
