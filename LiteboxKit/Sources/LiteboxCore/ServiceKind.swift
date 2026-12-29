public enum ServiceKind: Sendable {
  case website
  case api
  case cache
  case database

  var scheme: String {
    switch self {
    case .website, .api: "http"
    case .cache: "redis"
    case .database: "postgres"
    }
  }
}
