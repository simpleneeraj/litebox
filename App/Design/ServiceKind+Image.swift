import LiteboxCore

extension ServiceKind {
  var symbol: String {
    switch self {
    case .website: "globe"
    case .api: "curlybraces"
    case .cache: "bolt"
    case .database: "cylinder.split.1x2"
    }
  }
}
