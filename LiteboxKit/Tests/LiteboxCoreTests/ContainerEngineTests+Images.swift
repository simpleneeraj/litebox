import Testing

@testable import LiteboxCore

extension ContainerEngineTests {
  private func intelService() -> Service {
    var settings = ServiceSettings()
    settings.command = ["sleep", "60"]
    settings.volumes = [VolumeMount(source: .volume("data"), path: "/data")]
    return Service(
      name: "old", kind: .api, source: .image("amd64/busybox:latest"), port: nil, settings: settings)
  }

  @Test func anIntelOnlyImageRunsAndItsVolumeIsRemovedOnlyWhenAsked() async throws {
    let old = intelService()
    try await withProject(project("intel", services: [old])) { project in
      #expect(try await engine.start(old, in: project) == .intel)
      #expect(try await engine.start(old, in: project) == .intel)
      #expect(try await engine.restored(project).service("old")?.runsThroughRosetta == true)
      try await engine.stop([old], in: project)
      let volumes = try await engine.volumes(of: project)
      #expect(volumes.map(\.name) == ["data"])
      #expect(try #require(volumes.first?.bytes) > 0)
      try await engine.remove(volumes, of: project)
      #expect(try await engine.volumes(of: project).isEmpty)
      #expect(try await engine.containers(of: project).isEmpty)
    }
  }

  @Test func aMissingImageIsExplained() async throws {
    let web = Service(name: "web", kind: .website, source: .image("ghcr.io/apple/private-nope:1"), port: nil)
    try await withProject(project("missing", services: [web])) { project in
      await #expect(
        throws: ImageError.privateOrMissing(image: "ghcr.io/apple/private-nope:1", registry: "ghcr.io")
      ) { try await engine.start(web, in: project) }
    }
  }
}
