import Yams

enum PortReader {
  static func ports(in node: Node) throws -> [PortMapping] {
    if let mapping = node.mapping { return try longForm(mapping, node: node) }
    let text = try node.requiredText()
    let halves = text.split(separator: "/", maxSplits: 1)
    let parts = (halves.first ?? "").split(separator: ":", omittingEmptySubsequences: false)
    guard let containers = parts.last.flatMap(range), (1...3).contains(parts.count) else {
      throw node.invalid("“\(text)” is not a port.")
    }
    let macText = parts.count == 1 ? "" : parts[parts.count - 2]
    guard let macs = macText.isEmpty ? containers : range(macText), macs.count == containers.count else {
      throw node.invalid("“\(text)” is not a port.")
    }
    return zip(macs, containers).map {
      PortMapping(mac: $0, container: $1, isUDP: halves.last == "udp")
    }
  }

  private static func longForm(_ mapping: Node.Mapping, node: Node) throws -> [PortMapping] {
    guard let target = mapping["target"]?.text.flatMap({ Int($0) }) else {
      throw node.invalid("This port has no target.")
    }
    let published = mapping["published"]?.text
    guard let mac = published.map({ Int($0) }) ?? target else {
      throw node.invalid("“\(published ?? "")” is not a port.")
    }
    let isUDP = mapping["protocol"]?.text == "udp"
    return [PortMapping(mac: mac, container: target, isUDP: isUDP)]
  }

  private static func range(_ text: Substring) -> ClosedRange<Int>? {
    let ends = text.split(separator: "-", maxSplits: 1).map { Int($0) }
    guard let first = ends.first ?? nil, let last = ends.last ?? nil, first <= last,
      (1...65535).contains(first), last <= 65535
    else { return nil }
    return first...last
  }
}
