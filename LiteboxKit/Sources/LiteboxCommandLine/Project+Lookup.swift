import LiteboxCore

extension Project {
  func requiredService(_ name: String) throws -> Service {
    if let service = service(name) { return service }
    throw ServiceFailure(
      "\(self.name) has no service named \(name)",
      why: "The Compose file has \(services.map(\.name).joined(separator: ", ")).",
      nextStep: "Use one of these names.")
  }
}
