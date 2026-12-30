struct ProjectNames {
  static let prefix = "litebox-"

  let network: String

  init(_ project: Project) {
    let words = project.name.lowercased().prefix(20)
      .split(omittingEmptySubsequences: false) { !Self.isAllowed($0) }
    network = "\(Self.prefix)\(words.joined(separator: "-"))-\(StableHash.text(of: project.folder))"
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
    case .build: container(for: service.id).lowercased()
    }
  }

  private static func isAllowed(_ character: Character) -> Bool {
    character.isASCII && (character.isLetter || character.isNumber)
  }
}
