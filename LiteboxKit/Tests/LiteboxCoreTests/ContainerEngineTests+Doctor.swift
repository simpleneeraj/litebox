import Testing

@testable import LiteboxCore

extension ContainerEngineTests {
  @Test func theDoctorsTestFindsNamesAndLeavesNothingBehind() async throws {
    let command = ContainerCommand()
    let lists = [
      ["list", "--all", "--quiet"], ["network", "list", "--quiet"], ["image", "list", "--quiet"],
    ]
    var before: [Set<Substring>] = []
    for list in lists { before.append(Set(try await command.run(list).split(separator: "\n"))) }
    try await engine.checkServiceNames()
    var after: [Set<Substring>] = []
    for list in lists { after.append(Set(try await command.run(list).split(separator: "\n"))) }
    #expect(after == before)
  }
}
