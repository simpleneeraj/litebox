import Foundation
import Testing

@testable import LiteboxCore

final class EditedProjectTests {
  private let folder = URL.temporaryDirectory.appending(path: UUID().uuidString)

  deinit {
    try? FileManager.default.removeItem(at: folder)
  }

  private func shop(
    name: String = "shop", image: String = "redis", more: String = ""
  ) throws -> ComposeProject {
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    try "{ name: \(name), services: { api: { image: \(image) \(more) } } }".write(
      to: folder.appending(path: "compose.yaml"), atomically: true, encoding: .utf8)
    return try ComposeProject(folder: folder, environment: [:])
  }

  private func running(_ compose: ComposeProject) -> Project {
    var project = compose.project
    project.setState(.running(megabytes: 10), of: "api")
    return project
  }

  @Test func aNewSettingIsUsed() throws {
    let project = running(try shop())
    #expect(project.edited(by: try shop(), accepting: []) == nil)
    let edited = try shop(image: "valkey")
    #expect(project.edited(by: edited, accepting: []) == edited.project)
  }

  @Test func anUnsupportedSettingNeedsConsent() throws {
    let project = running(try shop())
    let edited = try shop(image: "valkey", more: ", hostname: api")
    #expect(edited.needsConsent(beyond: []))
    #expect(!edited.needsConsent(beyond: edited.unsupportedNames.union(["api.privileged"])))
    #expect(project.edited(by: edited, accepting: []) == nil)
    #expect(project.edited(by: edited, accepting: edited.unsupportedNames) == edited.project)
  }

  @Test func aNewNameWaitsUntilNothingRuns() throws {
    var project = running(try shop())
    let renamed = try shop(name: "store")
    #expect(project.edited(by: renamed, accepting: []) == nil)
    project.turnOff()
    #expect(project.edited(by: renamed, accepting: []) == renamed.project)
  }
}
