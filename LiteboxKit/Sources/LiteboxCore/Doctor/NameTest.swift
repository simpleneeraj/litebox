import Foundation

enum NameTest {
  static let image = "docker.io/library/alpine:3"
  private static let port = 8080

  static func project(in folder: URL) -> Project {
    var project = Project(
      name: "litebox-doctor", folder: folder.path, servicesInStartOrder: [server, client])
    project.isTest = true
    project.downloadAnyway()
    project.queueServices()
    return project
  }

  private static var server: Service {
    var settings = ServiceSettings()
    settings.command = ["nc", "-lk", "-p", String(port), "-e", "true"]
    var service = Service(name: "server", kind: .api, source: .image(image), port: port, settings: settings)
    service.composePort = nil
    return service
  }

  static var client: Service {
    var check = HealthCheck(command: ["nc", "-z", "server", String(port)])
    check.interval = .seconds(1)
    check.timeout = .seconds(5)
    check.retries = 5
    var settings = ServiceSettings()
    settings.command = ["sleep", "300"]
    settings.dependsOn = ["server"]
    settings.healthCheck = check
    return Service(name: "client", kind: .api, source: .image(image), port: nil, settings: settings)
  }
}
