struct ContainerStats: Decodable {
  let id: String?
  let memoryUsageBytes: Int?

  var megabytes: Int? {
    memoryUsageBytes.map { $0 / 1_048_576 }
  }
}
