import Foundation

public struct ServiceContainer: Identifiable, Equatable, Sendable {
  public let id: String
  public let service: String
  public let isRunning: Bool
  public let address: String?
  let configHash: String?
}

extension ServiceContainer: Decodable {
  private struct Configuration: Decodable {
    let labels: [String: String]?
  }

  private struct Status: Decodable {
    let state: String?
    let networks: [Network]?
  }

  private struct Network: Decodable {
    let ipv4Address: String?
  }

  private enum CodingKeys: CodingKey {
    case id, configuration, status
  }

  public init(from decoder: any Decoder) throws {
    let values = try decoder.container(keyedBy: CodingKeys.self)
    let labels = try values.decodeIfPresent(Configuration.self, forKey: .configuration)?.labels ?? [:]
    let status = try values.decodeIfPresent(Status.self, forKey: .status)
    id = try values.decode(String.self, forKey: .id)
    service = labels[ContainerLabel.service] ?? ""
    configHash = labels[ContainerLabel.configHash]
    isRunning = status?.state == "running"
    address = status?.networks?.first?.ipv4Address?.split(separator: "/").first.map(String.init)
  }
}
