import Foundation
import Testing

@testable import LiteboxCore

struct ExampleTests {
  private static let folder = URL(filePath: #filePath).appending(path: "../../../../Examples").standardized

  @Test(arguments: ["laravel-mysql", "node-postgres", "python-redis"])
  func everyExampleUsesOnlyWhatIsSupported(name: String) throws {
    let folder = Self.folder.appending(path: name)
    let compose = try ComposeProject(folder: folder, environment: [:])
    #expect(compose.unsupportedKeys.isEmpty)
    #expect(compose.project.website != nil)
    for service in compose.project.services {
      switch service.source {
      case .image: #expect(service.publishedPorts.isEmpty, "\(service.name) publishes a data port")
      case .build(let settings):
        let file = folder.appending(path: settings.folder).appending(
          path: settings.dockerfile ?? "Dockerfile")
        #expect(FileManager.default.fileExists(atPath: file.path))
      }
    }
  }
}
