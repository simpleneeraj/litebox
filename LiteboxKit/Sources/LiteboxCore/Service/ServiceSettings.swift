public struct ServiceSettings: Equatable, Sendable {
  public var platform: Platform?
  public var command: [String] = []
  public var environment: [String: String] = [:]
  public var volumes: [VolumeMount] = []
  public var morePorts: [PortMapping] = []
  public var dependsOn: [String] = []
  public var healthCheck: HealthCheck?
  public var restart = RestartPolicy.never

  public init() {}
}
