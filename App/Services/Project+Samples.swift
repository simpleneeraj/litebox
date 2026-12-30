import LiteboxCore

extension Project {
  static let samples = [
    Project(
      name: "chai-shop", folder: "~/code/chai-shop",
      servicesInStartOrder: [
        Service(name: "db", kind: .database, source: .image("postgres:17"), port: 5432),
        Service(name: "cache", kind: .cache, source: .image("redis:7"), port: 6379),
        Service(
          name: "api", kind: .api, source: .build(BuildSettings(folder: "./api")), port: 8080,
          settings: .needing("db", "cache")),
        Service(
          name: "web", kind: .website, source: .build(BuildSettings(folder: "./web")), port: 3000,
          settings: .needing("api")),
      ]),
    Project(
      name: "blog-api", folder: "~/code/blog-api",
      servicesInStartOrder: [
        Service(name: "db", kind: .database, source: .image("postgres:17"), port: 5434),
        Service(
          name: "api", kind: .api, source: .build(BuildSettings(folder: ".")), port: 8000,
          settings: .needing("db")),
      ]),
    Project(
      name: "notes-ai", folder: "~/code/notes-ai",
      servicesInStartOrder: [
        Service(name: "db", kind: .database, source: .image("postgres:17"), port: 5432),
        Service(
          name: "web", kind: .website, source: .build(BuildSettings(folder: ".")), port: 3100,
          settings: .needing("db")),
      ]),
  ]
}

extension ServiceSettings {
  fileprivate static func needing(_ services: String...) -> ServiceSettings {
    var settings = ServiceSettings()
    settings.dependsOn = services
    return settings
  }
}

extension ServiceFailure {
  nonisolated static let sample = ServiceFailure(
    title: "api stopped with exit code 1", nextStep: "Read its last log lines, then restart it.",
    lastLines: ["connecting to postgres at db:5432", "password authentication failed for user postgres"])

  nonisolated static let fullDiskSample = ServiceFailure.engine(LowDiskSpace(freeBytes: 2_100_000_000))
}

extension PortConflict {
  nonisolated static let sample = PortConflict(
    port: 5432, owner: PortOwner(program: "postgres", processID: 812), freePort: 5433)
}

extension ProjectStore {
  static var sample: ProjectStore {
    ProjectStore(projects: Project.samples, engine: SampleEngine())
  }
}
