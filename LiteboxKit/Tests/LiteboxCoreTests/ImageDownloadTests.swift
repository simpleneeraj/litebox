import Foundation
import Testing

@testable import LiteboxCore
@testable import LiteboxTestSupport

struct ImageDownloadTests {
  private static let armPull = "image pull --platform linux/arm64 --progress none team/app:1"
  private static let intelPull = "image pull --platform linux/amd64 --progress none team/app:1"

  private func project(platform: Platform? = nil, environment: [String: String] = [:]) -> Project {
    var settings = ServiceSettings()
    settings.platform = platform
    settings.environment = environment
    settings.volumes = [VolumeMount(source: .volume("data"), path: "/data")]
    let app = Service(name: "app", kind: .api, source: .image("team/app:1"), port: nil, settings: settings)
    return Project(name: "shop", folder: "/shop", servicesInStartOrder: [app])
  }

  private func missingImage(pull: String) throws -> FakeTool {
    try FakeTool("\"image inspect\"*) fail 'image not found' ;;\n\(pull)")
  }

  private func savedImage(_ architecture: String, pull: String = "") throws -> FakeTool {
    let image = #"[{"variants":[{"config":{"architecture":"\#(architecture)"}}]}]"#
    return try FakeTool("\"image inspect\"*) echo '\(image)' ;;\n\(pull)")
  }

  private func start(_ project: Project, with engine: ContainerEngine) async throws -> Platform {
    try await engine.start(project.services[0], in: project)
  }

  @Test func downloadsOnlyTheAppleSiliconVersion() async throws {
    let tool = try missingImage(pull: "")
    #expect(try await start(project(), with: tool.engine()) == .appleSilicon)
    #expect(tool.calls(startingWith: "image pull") == [Self.armPull])
    #expect(tool.calls(startingWith: "run").allSatisfy { $0.contains("--platform linux/arm64") })
  }

  @Test func downloadsTheVersionTheFileAsksFor() async throws {
    let tool = try missingImage(pull: "")
    #expect(try await start(project(platform: .intel), with: tool.engine()) == .intel)
    #expect(tool.calls(startingWith: "image pull") == [Self.intelPull])
  }

  @Test(arguments: ["intelIndex", "intelManifest"])
  func anIntelOnlyImageRunsThroughRosetta(_ error: String) async throws {
    let reason = try Fixture.imageError(error)
    let tool = try missingImage(pull: "*\"pull --platform linux/arm64\"*) fail '\(reason)' ;;")
    #expect(try await start(project(), with: tool.engine()) == .intel)
    #expect(tool.calls(startingWith: "image pull") == [Self.armPull, Self.intelPull])
    #expect(tool.calls(startingWith: "run").count == 2)
    #expect(tool.calls(startingWith: "run").allSatisfy { $0.contains("--platform linux/amd64") })
  }

  @Test func anImageOnThisMacIsNotDownloadedAgain() async throws {
    let tool = try savedImage("arm64")
    #expect(try await start(project(), with: tool.engine(freeBytes: 0)) == .appleSilicon)
    #expect(tool.calls(startingWith: "image pull").isEmpty)
  }

  @Test func aSavedIntelImageStillStartsOffline() async throws {
    let reason = try Fixture.imageError("refused")
    let tool = try savedImage("amd64", pull: "\"image pull\"*) fail '\(reason)' ;;")
    #expect(try await start(project(), with: tool.engine()) == .intel)
  }

  @Test func aSavedIntelImageStartsOnANearlyFullDisk() async throws {
    let tool = try savedImage("amd64")
    #expect(try await start(project(), with: tool.engine(freeBytes: 0)) == .intel)
    #expect(tool.calls(startingWith: "image pull").isEmpty)
    await #expect(throws: LowDiskSpace.self) {
      try await start(project(platform: .appleSilicon), with: tool.engine(freeBytes: 0))
    }
  }

  @Test(arguments: [Platform.appleSilicon, nil])
  func anImageWithoutTheRightVersionSaysSo(_ platform: Platform?) async throws {
    let reason = try Fixture.imageError("intelIndex")
    let tool = try missingImage(pull: "\"image pull\"*) fail '\(reason)' ;;")
    await #expect(throws: ImageError.platformMissing(image: "team/app:1", wanted: platform)) {
      try await start(project(platform: platform), with: tool.engine())
    }
  }

  @Test func aFailedDownloadSaysWhy() async throws {
    let reason = try Fixture.imageError("refused")
    let tool = try missingImage(pull: "\"image pull\"*) fail '\(reason)' ;;")
    await #expect(throws: ImageError.unreachable(registry: "docker.io")) {
      try await start(project(), with: tool.engine())
    }
    #expect(tool.calls(startingWith: "run").isEmpty)
  }

  @Test func aNearlyFullDiskStopsTheDownloadUntilItIsAllowed() async throws {
    let tool = try missingImage(pull: "")
    let engine = tool.engine(freeBytes: DiskSpace.leastFreeBytes - 1)
    var project = project()
    await #expect(throws: LowDiskSpace(freeBytes: DiskSpace.leastFreeBytes - 1)) {
      try await start(project, with: engine)
    }
    #expect(tool.calls(startingWith: "image pull").isEmpty)
    project.downloadAnyway()
    _ = try await start(project, with: engine)
    #expect(tool.calls(startingWith: "image pull") == [Self.armPull])
  }

  @Test func onlyALowDiskOffersToDownloadAnyway() {
    #expect(ServiceFailure.engine(LowDiskSpace(freeBytes: 1)).canDownloadAnyway)
    #expect(!ServiceFailure.engine(EngineError.notInstalled).canDownloadAnyway)
    #expect(!DiskSpace.isNearlyFull(freeBytes: DiskSpace.leastFreeBytes))
    #expect((DiskSpace.freeBytes(at: URL(filePath: "/nowhere")) ?? 0) > 0)
  }
}
