import Foundation

enum StableHash {
  static func text(of value: String) -> String {
    let hash = value.utf8.reduce(UInt32(2_166_136_261)) { ($0 ^ UInt32($1)) &* 16_777_619 }
    return String(format: "%08x", hash)
  }
}
