public enum ServiceSource: Equatable, Sendable {
  case image(String)
  case build(BuildSettings)

  public var title: String {
    switch self {
    case .image(let name): name
    case .build(let settings): "Built from \(settings.folder)"
    }
  }
}
