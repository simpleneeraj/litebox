public enum RestartPolicy: Equatable, Sendable {
  case never
  case onFailure
  case always
}
