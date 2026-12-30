public enum ServiceSource: Equatable, Sendable {
  case image(String)
  case build(BuildSettings)

  public var title: String {
    switch self {
    case .image(let name): name
    case .build(let settings) where settings.folder == ".": "Built from the project folder"
    case .build(let settings): "Built from \(settings.folder)"
    }
  }

  var imageName: String? {
    if case .image(let name) = self { name } else { nil }
  }

  var buildArguments: [String: String] {
    if case .build(let settings) = self { settings.arguments } else { [:] }
  }
}
