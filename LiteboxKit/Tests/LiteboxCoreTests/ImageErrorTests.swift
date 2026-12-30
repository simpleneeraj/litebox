import Testing

@testable import LiteboxCore

struct ImageErrorTests {
  private func error(_ name: String, image: String?) throws -> ImageError? {
    ImageError(reason: try Fixture.imageError(name), image: image)
  }

  @Test(arguments: ["unknownHost", "refused", "timedOut"])
  func anUnansweredRequestLooksOffline(_ name: String) throws {
    guard case .unreachable = try error(name, image: "postgres:17") else {
      Issue.record("\(name) was not seen as offline")
      return
    }
  }

  @Test func tellsTheThreeProblemsApart() throws {
    #expect(try error("refused", image: "postgres:17") == .unreachable(registry: "docker.io"))
    #expect(
      try error("rateLimited", image: "localhost:39555/team/app:1")
        == .rateLimited(registry: "localhost:39555"))
    #expect(
      try error("private", image: "ghcr.io/apple/private-nope:1")
        == .privateOrMissing(image: "ghcr.io/apple/private-nope:1", registry: "ghcr.io"))
    #expect(
      try error("wrongTag", image: "alpine:nosuchtag")
        == .privateOrMissing(image: "alpine:nosuchtag", registry: "docker.io"))
  }

  @Test func namesTheImageABuildNeeds() throws {
    #expect(
      try error("missingBase", image: nil)
        == .privateOrMissing(image: "thisdoesnotexist-zz:1", registry: "docker.io"))
  }

  @Test func otherErrorsKeepTheirOwnWords() throws {
    #expect(try error("unavailable", image: "x") == nil)
  }

  @Test(arguments: ["intelIndex", "intelManifest", "intelBase"])
  func knowsWhenThereIsNoAppleSiliconVersion(_ name: String) throws {
    #expect(try error(name, image: "x") == .platformMissing(image: "x", wanted: nil))
  }

  @Test func eachProblemHasItsOwnMessageAndNextStep() {
    let errors: [ImageError] = [
      .unreachable(registry: "docker.io"), .rateLimited(registry: "docker.io"),
      .privateOrMissing(image: "x", registry: "docker.io"),
      .platformMissing(image: "x", wanted: .appleSilicon), .platformMissing(image: "x", wanted: nil),
    ]
    let failures = errors.map(ServiceFailure.engine)
    #expect(Set(failures.map(\.title)).count == errors.count)
    #expect(Set(failures.map(\.nextStep)).count == errors.count)
    #expect(Set(failures.map(\.lastLines)).count == errors.count)
  }
}
