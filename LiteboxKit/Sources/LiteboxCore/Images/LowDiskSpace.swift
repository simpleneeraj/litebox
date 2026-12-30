import Foundation

public struct LowDiskSpace: Error, Equatable {
  public let freeBytes: Int64

  public init(freeBytes: Int64) {
    self.freeBytes = freeBytes
  }
}

extension LowDiskSpace: LocalizedError {
  public var errorDescription: String? { "This Mac’s disk is nearly full" }

  public var failureReason: String? {
    "Only \(freeBytes.formatted(.byteCount(style: .file))) is free, and an image must be downloaded or built first."
  }

  public var recoverySuggestion: String? { "Free up some space and try again, or download it anyway." }
}
