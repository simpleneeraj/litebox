import Foundation
import Testing

@testable import LiteboxCore

struct PlatformTests {
  @Test(arguments: [
    ("linux/arm64", Platform.appleSilicon), ("linux/arm64/v8", .appleSilicon), ("aarch64", .appleSilicon),
    ("linux/amd64", .intel), ("linux/x86_64", .intel), ("Linux/AMD64", .intel),
  ])
  func readsTheNamesComposeFilesUse(_ text: String, _ platform: Platform) {
    #expect(Platform(composeText: text) == platform)
  }

  @Test(arguments: ["linux", "windows/amd64", "linux/arm/v7", "", "linux/amd64/a/b"])
  func refusesPlatformsAMacCannotRun(_ text: String) {
    #expect(Platform(composeText: text) == nil)
  }

  @Test func readsTheVersionsOfASavedImage() throws {
    let images = try JSONDecoder().decode([LocalImage].self, from: Fixture.data("image-intel"))
    #expect(images.first?.platforms == [.intel])
  }

  @Test func theComposeFileCanChooseAPlatform() throws {
    let folder = URL.temporaryDirectory.appending(path: UUID().uuidString)
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: folder) }
    try "services: { old: { image: x, platform: linux/amd64 }, new: { image: x } }"
      .write(to: folder.appending(path: "compose.yaml"), atomically: true, encoding: .utf8)
    let compose = try ComposeProject(folder: folder, environment: [:])
    #expect(compose.unsupportedKeys.isEmpty)
    #expect(compose.project.service("old")?.settings.platform == .intel)
    #expect(compose.project.service("new")?.settings.platform == nil)
  }
}
