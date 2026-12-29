enum StartOrder {
  static func sorted(_ services: [Service]) throws -> [Service] {
    var sorted: [Service] = []
    var path: [String] = []

    func visit(_ service: Service) throws {
      if sorted.contains(where: { $0.id == service.id }) { return }
      if let start = path.firstIndex(of: service.name) {
        throw ComposeError.circular(path[start...] + [service.name])
      }
      path.append(service.name)
      for other in services where service.settings.dependsOn.contains(other.name) {
        try visit(other)
      }
      path.removeLast()
      sorted.append(service)
    }

    try services.forEach(visit)
    return sorted
  }
}
