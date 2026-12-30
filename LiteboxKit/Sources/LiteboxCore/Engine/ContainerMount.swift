struct ContainerMount: Decodable {
  private struct Kind: Decodable {
    let volume: Volume?
  }

  private struct Volume: Decodable {
    let name: String?
  }

  private let type: Kind?

  var volume: String? { type?.volume?.name }
}
