import Foundation

extension Int {
  var memoryText: String {
    Int64(self * 1024 * 1024).formatted(.byteCount(style: .memory))
  }
}
