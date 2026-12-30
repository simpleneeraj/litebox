import Darwin

enum LocalPort {
  private static let longestWait: Int32 = 500

  static func answers(_ port: Int) -> Bool {
    guard let port = UInt16(exactly: port) else { return false }
    return answersOnIPv4(port) || answersOnIPv6(port)
  }

  private static func answersOnIPv4(_ port: UInt16) -> Bool {
    var address = sockaddr_in()
    address.sin_len = UInt8(MemoryLayout<sockaddr_in>.size)
    address.sin_family = sa_family_t(AF_INET)
    address.sin_port = port.bigEndian
    address.sin_addr.s_addr = INADDR_LOOPBACK.bigEndian
    return connects(to: address, family: AF_INET)
  }

  private static func answersOnIPv6(_ port: UInt16) -> Bool {
    var address = sockaddr_in6()
    address.sin6_len = UInt8(MemoryLayout<sockaddr_in6>.size)
    address.sin6_family = sa_family_t(AF_INET6)
    address.sin6_port = port.bigEndian
    address.sin6_addr = in6addr_loopback
    return connects(to: address, family: AF_INET6)
  }

  private static func connects<Address>(to address: Address, family: Int32) -> Bool {
    let descriptor = socket(family, SOCK_STREAM, 0)
    guard descriptor >= 0 else { return false }
    defer { close(descriptor) }
    _ = fcntl(descriptor, F_SETFL, O_NONBLOCK)
    let result = withUnsafePointer(to: address) { pointer in
      pointer.withMemoryRebound(to: sockaddr.self, capacity: 1) {
        connect(descriptor, $0, socklen_t(MemoryLayout<Address>.size))
      }
    }
    guard result != 0 else { return true }
    guard errno == EINPROGRESS else { return false }
    var waiting = pollfd(fd: descriptor, events: Int16(POLLOUT), revents: 0)
    guard poll(&waiting, 1, longestWait) > 0 else { return true }
    var failure: Int32 = 0
    var size = socklen_t(MemoryLayout<Int32>.size)
    getsockopt(descriptor, SOL_SOCKET, SO_ERROR, &failure, &size)
    return failure == 0
  }
}
