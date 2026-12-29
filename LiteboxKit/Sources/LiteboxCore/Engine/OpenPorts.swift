enum OpenPorts {
  private static let listening = "0A"
  private static let loopback = [
    "0100007F", "00000000000000000000000001000000", "0000000000000000FFFF00000100007F",
  ]

  static func ports(in table: String) -> Set<Int> {
    let ports = table.split(separator: "\n").compactMap { line -> Int? in
      let columns = line.split(separator: " ")
      guard columns.count > 3, columns[3] == listening else { return nil }
      let local = columns[1].split(separator: ":")
      guard local.count == 2, !loopback.contains(String(local[0])) else { return nil }
      return Int(local[1], radix: 16)
    }
    return Set(ports)
  }
}
