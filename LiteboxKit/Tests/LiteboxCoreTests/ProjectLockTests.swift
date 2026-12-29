import Foundation
import Testing

@testable import LiteboxCore

struct ProjectLockTests {
  @Test func onlyOneHolderPerProject() throws {
    let support = URL.temporaryDirectory.appending(path: UUID().uuidString)
    defer { try? FileManager.default.removeItem(at: support) }
    let shop = Project(name: "shop", folder: "/shop", servicesInStartOrder: [])
    let blog = Project(name: "blog", folder: "/blog", servicesInStartOrder: [])
    let first = try ProjectLock(project: shop, support: support)
    #expect(throws: EngineError.projectBusy("shop")) { try ProjectLock(project: shop, support: support) }
    try ProjectLock(project: blog, support: support).release()
    first.release()
    try ProjectLock(project: shop, support: support).release()
  }
}
