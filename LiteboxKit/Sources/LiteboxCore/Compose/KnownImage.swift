struct KnownImage {
  let kind: ServiceKind
  let scheme: String
  let port: Int?

  private static let all: [(name: String, image: KnownImage)] = [
    ("postgis", KnownImage(kind: .database, scheme: "postgres", port: 5432)),
    ("postgres", KnownImage(kind: .database, scheme: "postgres", port: 5432)),
    ("pgvector", KnownImage(kind: .database, scheme: "postgres", port: 5432)),
    ("mysql", KnownImage(kind: .database, scheme: "mysql", port: 3306)),
    ("mariadb", KnownImage(kind: .database, scheme: "mysql", port: 3306)),
    ("mongo", KnownImage(kind: .database, scheme: "mongodb", port: 27017)),
    ("redis", KnownImage(kind: .cache, scheme: "redis", port: 6379)),
    ("valkey", KnownImage(kind: .cache, scheme: "redis", port: 6379)),
    ("memcached", KnownImage(kind: .cache, scheme: "memcached", port: 11211)),
    ("rabbitmq", KnownImage(kind: .api, scheme: "amqp", port: 5672)),
    ("kafka", KnownImage(kind: .api, scheme: "kafka", port: 9092)),
    ("nginx", KnownImage(kind: .website, scheme: "http", port: 80)),
    ("caddy", KnownImage(kind: .website, scheme: "http", port: 80)),
  ]

  private static let websiteNames = ["web", "www", "site", "app", "frontend", "client", "ui"]

  static func matching(service: String, source: ServiceSource) -> KnownImage {
    if case .image(let reference) = source, let known = matching(reference: reference) { return known }
    let words = service.lowercased().split { !$0.isLetter }.map(String.init)
    let isWebsite = words.contains { websiteNames.contains($0) }
    return KnownImage(kind: isWebsite ? .website : .api, scheme: "http", port: nil)
  }

  private static func matching(reference: String) -> KnownImage? {
    let name = reference.split(separator: "/").last?.prefix { $0 != ":" && $0 != "@" } ?? ""
    return all.first { name == $0.name }?.image
  }
}
