struct ProjectNames {
  let network: String

  init(_ project: Project) {
    let letters = project.name.lowercased().map { $0.isASCII && ($0.isLetter || $0.isNumber) ? $0 : "-" }
    network = "litebox-\(String(letters.prefix(20)))-\(StableHash.text(of: project.folder))"
  }

  func container(for service: Service.ID) -> String {
    "\(network)-\(service)"
  }

  func volume(_ name: String) -> String {
    "\(network)-\(name)"
  }

  func image(for service: Service) -> String {
    switch service.source {
    case .image(let name): name
    case .build: container(for: service.id)
    }
  }
}
