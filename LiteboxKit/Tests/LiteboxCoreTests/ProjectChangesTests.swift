import Foundation
import Testing

@testable import LiteboxCore
@testable import LiteboxTestSupport

struct ProjectChangesTests {
  private let shop = Project(name: "shop", folder: "/shop", servicesInStartOrder: [])
  private let blog = Project(name: "blog", folder: "/blog", servicesInStartOrder: [])

  @Test(arguments: ["/hosts", "-db/config.json", ".lock"])
  func aFileBelongsToOneProject(ending: String) {
    let changes = ProjectChanges(paths: ["/support/\(ProjectNames(shop).network)\(ending)"])
    #expect(changes.concern(shop))
    #expect(!changes.concern(blog))
    #expect(!changes.concernOthers(than: [shop, blog]))
    #expect(changes.concernOthers(than: [blog]))
  }

  @Test func otherContainersDoNotMatter() {
    #expect(ProjectChanges(paths: ["/containers/buildkit/stdio.log", "/containers"]).isEmpty)
  }

  @Test(.timeLimit(.minutes(1))) func reportsEachChange() async throws {
    let tool = try FakeTool("")
    let engine = tool.engine()
    let changes = engine.changes()
    let writing = Task {
      while !Task.isCancelled {
        try engine.lock(shop).release()
        try FileManager.default.removeItem(
          at: engine.support.appending(path: "\(ProjectNames(shop).network).lock"))
        try await Task.sleep(for: .milliseconds(200))
      }
    }
    let first = await changes.first { _ in true }
    writing.cancel()
    #expect(first?.concern(shop) == true)
  }

  @Test func onlyRealSettingsCount() {
    var db = Service(name: "db", kind: .database, source: .image("postgres"), port: 5432)
    let project = Project(name: "shop", folder: "/shop", servicesInStartOrder: [db])
    db.state = .running(megabytes: 10)
    db.choose(.closed, insteadOf: 5432)
    #expect(project.hasSameSettings(as: Project(name: "shop", folder: "/shop", servicesInStartOrder: [db])))
    #expect(!project.hasSameSettings(as: shop))
  }
}
