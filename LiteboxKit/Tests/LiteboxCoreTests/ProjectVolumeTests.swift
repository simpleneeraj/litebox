import Foundation
import Testing

@testable import LiteboxCore
@testable import LiteboxTestSupport

struct ProjectVolumeTests {
  private let project = Project(name: "shop", folder: "/shop", servicesInStartOrder: [])

  private var network: String { ProjectNames(project).network }

  private func volume(_ name: String, label: String?, source: String = "/nowhere") -> String {
    let labels = label.map { #"{"litebox.project":"\#($0)"}"# } ?? "{}"
    return #"{"id":"\#(name)","configuration":{"labels":\#(labels),"source":"\#(source)","new":1}}"#
  }

  private func container(_ id: String, project: String?, volume: String) -> String {
    let labels = project.map { #"{"litebox.project":"\#($0)","litebox.service":"\#(id)"}"# } ?? "{}"
    let mounts = #"[{"type":{"volume":{"name":"\#(volume)"}}},{"type":{"virtiofs":{}}}]"#
    return #"{"id":"\#(id)","configuration":{"labels":\#(labels),"mounts":\#(mounts)}}"#
  }

  private func tool(volumes: [String], containers: [String] = []) throws -> FakeTool {
    try FakeTool(
      """
      "volume list"*) echo '[\(volumes.joined(separator: ","))]' ;;
      "list --all --format json") echo '[\(containers.joined(separator: ","))]' ;;
      """)
  }

  @Test func readsTheToolsOwnOutput() throws {
    let records = try JSONDecoder().decode([VolumeRecord].self, from: Fixture.data("volumes"))
    #expect(records.map(\.id) == ["zz-core-plain", "litebox-shop-data"])
    #expect(records.last?.configuration?.labels?["litebox.project"] == "litebox-shop")
  }

  @Test func listsOnlyTheVolumesOfTheProjectWithTheirSize() async throws {
    let file = URL.temporaryDirectory.appending(path: UUID().uuidString)
    try Data(count: 50_000).write(to: file)
    defer { try? FileManager.default.removeItem(at: file) }
    let tool = try tool(volumes: [
      volume("\(network)-data", label: network, source: file.path),
      volume("\(network)-lookalike", label: nil), volume("other", label: "litebox-other"),
    ])
    let volumes = try await tool.engine().volumes(of: project)
    #expect(volumes.map(\.name) == ["data"])
    #expect(try #require(volumes.first?.bytes) >= 50_000)
  }

  @Test func removesExactlyTheChosenVolumesAndTheContainersThatHoldThem() async throws {
    let tool = try tool(
      volumes: [volume("\(network)-data", label: network), volume("\(network)-cache", label: network)],
      containers: [
        container("db", project: network, volume: "\(network)-data"),
        container("web", project: network, volume: "\(network)-cache"),
        container("mine", project: nil, volume: "other"),
      ])
    let engine = tool.engine()
    let data = try await engine.volumes(of: project).filter { $0.name == "data" }
    try await engine.remove(data, of: project)
    #expect(tool.calls(startingWith: "delete") == ["delete --force db"])
    #expect(tool.calls(startingWith: "volume delete") == ["volume delete \(network)-data"])
  }

  @Test func neverRemovesAVolumeMadeOutsideTheProject() async throws {
    let tool = try tool(volumes: [volume("\(network)-data", label: network), volume("other", label: nil)])
    let stranger = ProjectVolume(id: "other", name: "other", bytes: nil)
    let engine = tool.engine()
    await #expect(throws: EngineError.volumesChanged(project: "shop")) {
      try await engine.remove(engine.volumes(of: project) + [stranger], of: project)
    }
    #expect(tool.calls(startingWith: "volume delete").isEmpty)
  }

  @Test func leavesContainersMadeOutsideTheProjectAlone() async throws {
    let tool = try tool(
      volumes: [volume("\(network)-data", label: network)],
      containers: [container("backup", project: nil, volume: "\(network)-data")])
    let engine = tool.engine()
    await #expect(throws: EngineError.volumeInUse(container: "backup")) {
      try await engine.remove(engine.volumes(of: project), of: project)
    }
    #expect(tool.calls(startingWith: "delete").isEmpty)
    #expect(tool.calls(startingWith: "volume delete").isEmpty)
  }

  @Test func deletingAProjectKeepsItsVolumes() async throws {
    let db = container("db", project: network, volume: "\(network)-data")
    let tool = try FakeTool(
      """
      "list --all --label litebox.project=\(network) "*) echo '[\(db)]' ;;
      "network list"*) echo "\(network)" ;;
      """)
    try await tool.engine().delete(project)
    let changes = tool.calls.filter { !$0.contains("list") }
    #expect(changes == ["delete --force db", "network delete \(network)"])
  }

  @Test func stoppingOnlyStopsTheProjectsOwnContainers() async throws {
    let api = Service(name: "api", kind: .api, source: .image("x"), port: nil)
    let shop = Project(name: "shop", folder: "/shop", servicesInStartOrder: [api])
    let running =
      #"{"id":"a","configuration":{"labels":{"litebox.service":"api"}},"status":{"state":"running"}}"#
    let tool = try FakeTool("\"list --all --label litebox.project=\(network) \"*) echo '[\(running)]' ;;")
    try await tool.engine().stop([api], in: shop)
    #expect(tool.calls.filter { !$0.hasPrefix("list") } == ["stop a"])
  }
}
