import SwiftUI

struct CopyButton: View {
  let text: String

  @State private var copyCount = 0
  @State private var wasCopied = false

  var body: some View {
    Button(wasCopied ? "Copied" : "Copy", systemImage: systemImage, action: copy)
      .labelStyle(.iconOnly)
      .buttonStyle(.borderless)
      .contentTransition(.symbolEffect(.replace))
      .help("Copy")
      .accessibilityLabel(wasCopied ? "Copied" : "Copy \(text)")
      .task(id: copyCount) {
        guard copyCount > 0 else { return }
        try? await Task.sleep(for: .seconds(1.5))
        wasCopied = false
      }
  }

  private var systemImage: String { wasCopied ? "checkmark" : "doc.on.doc" }

  private func copy() {
    Clipboard.copy(text)
    wasCopied = true
    copyCount += 1
  }
}

#Preview {
  CopyButton(text: "http://localhost:3000")
    .padding()
}
