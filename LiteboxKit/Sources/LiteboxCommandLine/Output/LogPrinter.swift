import Foundation
import LiteboxCore

struct LogPrinter: Sendable {
  private struct Line: Encodable {
    let service: String
    let text: String
  }

  private let output: @Sendable (String) -> Void
  private let isJSON: Bool
  private let nameWidth: Int?

  init(services: [Service], isJSON: Bool, output: @escaping @Sendable (String) -> Void) {
    self.output = output
    self.isJSON = isJSON
    nameWidth = services.count > 1 ? services.map(\.name.count).max() : nil
  }

  func show(_ text: String, from service: Service) throws {
    if isJSON {
      output(try JSONText.line(Line(service: service.name, text: text)))
    } else if let nameWidth {
      output("\(service.name.padding(toLength: nameWidth, withPad: " ", startingAt: 0)) | \(text)")
    } else {
      output(text)
    }
  }
}
