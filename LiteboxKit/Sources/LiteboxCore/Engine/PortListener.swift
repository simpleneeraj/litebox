struct PortListener: Equatable {
  private static let localAddresses = ["*", "127.0.0.1", "[::1]"]

  let port: Int
  let isUDP: Bool
  let owner: PortOwner

  static func listeners(in fields: String) -> [PortListener] {
    var processID = 0
    var program = ""
    var isUDP = false
    var listeners: [PortListener] = []
    for line in fields.split(separator: "\n") {
      let value = String(line.dropFirst())
      switch line.first {
      case "p": processID = Int(value) ?? 0
      case "c": program = value.replacing("\\x20", with: " ")
      case "P": isUDP = value == "UDP"
      case "n":
        guard let port = localPort(in: value) else { continue }
        let owner = PortOwner(program: program, processID: processID)
        listeners.append(PortListener(port: port, isUDP: isUDP, owner: owner))
      default: break
      }
    }
    return listeners
  }

  private static func localPort(in name: String) -> Int? {
    guard let colon = name.lastIndex(of: ":"), localAddresses.contains(String(name[..<colon])) else {
      return nil
    }
    return Int(name[name.index(after: colon)...])
  }
}
