import Foundation

enum DiskSpace {
  static let leastFreeBytes: Int64 = 5_000_000_000

  static func isNearlyFull(freeBytes: Int64) -> Bool {
    freeBytes < leastFreeBytes
  }

  static func freeBytes(at folder: URL) -> Int64? {
    let keys: Set<URLResourceKey> = [
      .volumeAvailableCapacityForImportantUsageKey, .volumeAvailableCapacityKey,
    ]
    let existing = FileManager.default.fileExists(atPath: folder.path) ? folder : .homeDirectory
    guard let values = try? existing.resourceValues(forKeys: keys) else { return nil }
    let known = [
      values.volumeAvailableCapacityForImportantUsage, values.volumeAvailableCapacity.map(Int64.init),
    ]
    return known.compactMap(\.self).max()
  }
}
