import Testing

@testable import LiteboxCore

struct ServiceSourceTests {
  @Test func theTitleNamesTheFolderInPlainWords() {
    #expect(ServiceSource.build(BuildSettings(folder: ".")).title == "Built from the project folder")
    #expect(ServiceSource.build(BuildSettings(folder: "api")).title == "Built from api")
  }
}
