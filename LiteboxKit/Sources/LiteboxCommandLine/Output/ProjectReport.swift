import LiteboxCore

struct ProjectReport: Encodable {
  let name: String
  let folder: String
  let services: [ServiceReport]

  init(_ project: Project) {
    let secrets = Secrets(project)
    name = project.name
    folder = project.folder
    services = project.services.map { ServiceReport($0, hiding: secrets) }
  }
}
