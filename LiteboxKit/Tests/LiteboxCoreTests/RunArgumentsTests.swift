import Foundation
import Testing

@testable import LiteboxCore

struct RunArgumentsTests {
  private func project(_ port: Int = 5432, folder: String = "/code/shop") -> Project {
    var settings = ServiceSettings()
    settings.environment = ["B": "two words; $(x)", "A": "1"]
    settings.command = ["postgres", "-c", "log_statement=all"]
    settings.volumes = [
      VolumeMount(source: .volume("data"), path: "/data"),
      VolumeMount(source: .folder("/code/shop/seed"), path: "/seed", isReadOnly: true),
    ]
    settings.morePorts = [PortMapping(mac: 9000, container: 9001, isUDP: true)]
    let db = Service(
      name: "db", kind: .database, source: .image("postgres:17"), port: port, settings: settings)
    return Project(name: "My Shop", folder: folder, servicesInStartOrder: [db])
  }

  private func arguments(_ project: Project) -> RunArguments {
    RunArguments(
      service: project.services[0], project: project, hostsFile: URL(filePath: "/support/hosts"))
  }

  @Test func namesAreSafeAndDifferPerFolder() {
    let names = ProjectNames(project())
    #expect(names.network.hasPrefix("litebox-my-shop-"))
    #expect(names.container(for: "db") == "\(names.network)-db")
    #expect(names.network == ProjectNames(project()).network)
    #expect(names.network != ProjectNames(project(folder: "/other/shop")).network)
  }

  @Test func theFillerNameFitsInSixtyThreeCharacters() {
    let volume = NewVolume(
      name: String(repeating: "long", count: 30), project: "p", path: "/data", image: "x",
      platform: .appleSilicon)
    #expect(volume.filler.count <= 63)
  }

  @Test func builtImagesHaveLowercaseNames() {
    let web = Service(name: "Web", kind: .website, source: .build(BuildSettings(folder: ".")), port: 80)
    #expect(ProjectNames(project()).image(for: web).hasSuffix("-web"))
  }

  @Test func valuesStayWholeArguments() {
    let all = arguments(project()).all
    #expect(all.contains("B=two words; $(x)"))
    #expect(all.contains("127.0.0.1:5432:5432/tcp"))
    #expect(all.contains("/support/hosts:/etc/hosts"))
    #expect(all.contains("127.0.0.1:9000:9001/udp"))
    #expect(all.contains("\(ProjectNames(project()).network)-data:/data"))
    #expect(all.contains("/code/shop/seed:/seed:ro"))
    #expect(all.suffix(4) == ["postgres:17", "postgres", "-c", "log_statement=all"])
  }

  @Test func theHashChangesOnlyWithTheSettings() {
    #expect(arguments(project()).configHash == arguments(project()).configHash)
    #expect(arguments(project()).configHash != arguments(project(5433)).configHash)
  }

  @Test func theAppleSiliconVersionRunsUnlessTheFileSaysOtherwise() {
    var settings = ServiceSettings()
    #expect(arguments(project()).all.contains("linux/arm64"))
    settings.platform = .intel
    let web = Service(name: "web", kind: .website, source: .image("x"), port: nil, settings: settings)
    let shop = Project(name: "shop", folder: "/code/shop", servicesInStartOrder: [web])
    #expect(arguments(shop).all.contains("linux/amd64"))
    #expect(web.runsThroughRosetta)
  }

  @Test func theHashFollowsTheFileAndNotTheVersionThatWasFound() {
    var found = arguments(project())
    found.platform = .intel
    #expect(found.configHash == arguments(project()).configHash)
  }

  @Test func buildsFromPathsInsideTheProject() {
    var build = BuildSettings(folder: "./web")
    build.dockerfile = "Dockerfile.dev"
    build.target = "dev"
    build.arguments = ["NODE": "22"]
    let web = Service(name: "web", kind: .website, source: .build(build), port: 3000)
    let shop = Project(name: "shop", folder: "/code/shop", servicesInStartOrder: [web])
    let tag = ProjectNames(shop).container(for: "web")
    #expect(
      arguments(shop).build(build, platform: .intel) == [
        "build", "--progress", "plain", "--platform", "linux/amd64", "--tag", tag, "--file",
        "/code/shop/web/Dockerfile.dev",
        "--target", "dev", "--build-arg", "NODE=22", "/code/shop/web",
      ])
    #expect(arguments(shop).all.last == tag)
  }
}
