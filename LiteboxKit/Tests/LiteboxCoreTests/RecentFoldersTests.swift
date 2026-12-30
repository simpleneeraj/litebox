import Foundation
import Testing

@testable import LiteboxCore

struct RecentFoldersTests {
  private func withRecents(_ body: (RecentFolders) throws -> Void) throws {
    let name = "litebox-tests-\(UUID().uuidString)"
    let defaults = try #require(UserDefaults(suiteName: name))
    defer { defaults.removePersistentDomain(forName: name) }
    try body(RecentFolders(defaults: defaults))
  }

  @Test func theLastOpenedFolderComesFirstAndOnlyOnce() throws {
    try withRecents { recents in
      #expect(recents.paths.isEmpty)
      for path in ["/a", "/b", "/a"] { recents.add(path) }
      #expect(recents.paths == ["/a", "/b"])
      recents.remove("/a")
      #expect(recents.paths == ["/b"])
    }
  }

  @Test func keepsTheTenNewest() throws {
    try withRecents { recents in
      for number in 1...12 { recents.add("/\(number)") }
      #expect(recents.paths.count == 10)
      #expect(recents.paths.first == "/12")
      #expect(recents.paths.last == "/3")
    }
  }
}
