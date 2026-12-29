import LiteboxCore

extension Project {
  static let samples = [
    Project(
      name: "chai-shop", folder: "~/code/chai-shop",
      servicesInStartOrder: [
        Service(name: "db", kind: .database, source: "postgres:17", port: 5432),
        Service(name: "cache", kind: .cache, source: "redis:7", port: 6379),
        Service(name: "api", kind: .api, source: "Built from ./api", port: 8080),
        Service(name: "web", kind: .website, source: "Built from ./web", port: 3000),
      ]),
    Project(
      name: "blog-api", folder: "~/code/blog-api",
      servicesInStartOrder: [
        Service(name: "db", kind: .database, source: "postgres:17", port: 5434),
        Service(name: "api", kind: .api, source: "Built from .", port: 8000),
      ]),
    Project(
      name: "notes-ai", folder: "~/code/notes-ai",
      servicesInStartOrder: [
        Service(name: "db", kind: .database, source: "postgres:17", port: 5432),
        Service(name: "web", kind: .website, source: "Built from .", port: 3100),
      ]),
  ]
}

extension PortConflict {
  nonisolated static let sample = PortConflict(
    port: 5432, program: "postgres", processID: 812, freePort: 5433)
}

extension ProjectStore {
  static var sample: ProjectStore {
    ProjectStore(projects: Project.samples, engine: SampleEngine())
  }
}
