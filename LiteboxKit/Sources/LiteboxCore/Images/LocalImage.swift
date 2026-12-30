struct LocalImage: Decodable {
  private struct Variant: Decodable {
    let config: Config?
  }

  private struct Config: Decodable {
    let architecture: String?
  }

  private let variants: [Variant]?

  var platforms: Set<Platform> {
    Set((variants ?? []).compactMap(\.config?.architecture).compactMap(Platform.init(architecture:)))
  }
}
