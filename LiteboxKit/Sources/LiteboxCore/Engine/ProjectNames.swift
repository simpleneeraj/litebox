struct ProjectNames {
  let network: String

  init(_ project: Project) {
    let letters = project.name.lowercased().map { $0.isASCII && ($0.isLetter || $0.isNumber) ? $0 : "-" }
    network = "litebox-\(String(letters.prefix(20)))-\(StableHash.text(of: project.folder))"
  }

  func container(for service: Service.ID) -> String {
    "\(network)-\(service)"
  }
}
