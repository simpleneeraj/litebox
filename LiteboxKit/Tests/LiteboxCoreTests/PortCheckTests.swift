import Testing

@testable import LiteboxCore

struct PortCheckTests {
  private let fields = """
    p875
    cpostgres
    f7
    PTCP
    n127.0.0.1:5432
    p3570
    c2.1.358
    f8
    PTCP
    n[::1]:5433
    p864
    cGoogle\\x20Chrome
    f9
    PTCP
    n*:80
    f10
    PTCP
    n192.168.1.39:6379
    f11
    PUDP
    n192.168.1.39:7001->1.1.1.1:443
    p500
    cmDNSResponder
    f12
    PUDP
    n*:5353
    f13
    PUDP
    n*:*
    """

  private func service(_ name: String, port: Int, morePorts: [PortMapping] = []) -> Service {
    var settings = ServiceSettings()
    settings.morePorts = morePorts
    return Service(name: name, kind: .database, source: .image("x"), port: port, settings: settings)
  }

  private func container(_ service: String, in project: Project, port: Int) -> ServiceContainer {
    ServiceContainer(
      id: ProjectNames(project).container(for: service), service: service, isRunning: true, address: nil,
      startDate: nil, folder: project.folder, configHash: nil,
      publishedPorts: [PublishedPort(hostPort: port, count: 1, proto: "tcp")])
  }

  private func conflict(
    in project: Project, containers: [ServiceContainer] = [], hiddenPorts: Set<Int> = []
  ) -> PortConflict? {
    PortCheck(
      project: project, listeners: PortListener.listeners(in: fields), runningContainers: containers,
      answers: hiddenPorts.contains
    ).conflict(of: project.services[0])
  }

  private func project(_ services: Service...) -> Project {
    Project(name: "shop", folder: "/code/shop", servicesInStartOrder: services)
  }

  @Test func readsOnlyProgramsThatHoldALocalPort() {
    let listeners = PortListener.listeners(in: fields)
    #expect(listeners.map(\.port) == [5432, 5433, 80, 5353])
    #expect(listeners.map(\.owner.program) == ["postgres", "2.1.358", "Google Chrome", "mDNSResponder"])
    #expect(listeners.map(\.owner.processID) == [875, 3570, 864, 500])
    #expect(listeners.map(\.isUDP) == [false, false, false, true])
  }

  @Test func namesTheProgramAndSkipsPortsTheProjectNeeds() {
    let shop = project(service("db", port: 5432), service("other", port: 5434))
    #expect(
      conflict(in: shop)
        == PortConflict(port: 5432, owner: PortOwner(program: "postgres", processID: 875), freePort: 5435))
  }

  @Test func offersAnAllowedPortInsteadOfALowOne() {
    #expect(conflict(in: project(service("web", port: 80)))?.freePort == 8080)
  }

  @Test func aFreePortHasNoConflict() {
    #expect(conflict(in: project(service("web", port: 3000))) == nil)
    #expect(conflict(in: project(service("web", port: 5353))) == nil)
  }

  @Test func checksEveryPublishedPort() {
    let web = service("web", port: 3000, morePorts: [PortMapping(mac: 5353, container: 53, isUDP: true)])
    #expect(conflict(in: project(web))?.owner?.program == "mDNSResponder")
  }

  @Test func aProgramOfAnotherUserIsFoundWithoutItsName() {
    let shop = project(service("db", port: 6000))
    #expect(
      conflict(in: shop, hiddenPorts: [6000, 6001]) == PortConflict(port: 6000, owner: nil, freePort: 6002))
  }

  @Test func aLocalPortAnswersOnlyWhileAProgramListens() throws {
    let listener = try LocalListener()
    #expect(LocalPort.answers(listener.port))
    listener.stop()
    #expect(!LocalPort.answers(listener.port))
    #expect(!LocalPort.answers(99_999))
  }

  @Test func aServiceMayKeepItsOwnPort() {
    let shop = project(service("db", port: 5432))
    #expect(conflict(in: shop, containers: [container("db", in: shop, port: 5432)]) == nil)
  }

  @Test func namesTheServiceOfAnotherProject() {
    let blog = Project(name: "blog", folder: "/code/blog", servicesInStartOrder: [])
    let shop = project(service("db", port: 5432))
    #expect(
      conflict(in: shop, containers: [container("db", in: blog, port: 5432)])?.owner?.program == "db in blog")
  }
}
