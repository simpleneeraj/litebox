import Foundation

public struct Mac: Sendable {
  public static var current: Mac {
    Mac(version: ProcessInfo.processInfo.operatingSystemVersion, isAppleSilicon: hasAppleSilicon)
  }

  private static let oldestVersion = (26, 0)
  private static let firstWithSteadyNetworks = (27, 3)

  let version: OperatingSystemVersion
  let isAppleSilicon: Bool

  public init(version: OperatingSystemVersion, isAppleSilicon: Bool) {
    self.version = version
    self.isAppleSilicon = isAppleSilicon
  }

  var isRecentEnough: Bool {
    (version.majorVersion, version.minorVersion) >= Self.oldestVersion
  }

  var keepsProjectsConnected: Bool {
    (version.majorVersion, version.minorVersion) >= Self.firstWithSteadyNetworks
  }

  var versionText: String {
    "\(version.majorVersion).\(version.minorVersion).\(version.patchVersion)"
  }

  private static var hasAppleSilicon: Bool {
    var isPresent: Int32 = 0
    var size = MemoryLayout<Int32>.size
    return sysctlbyname("hw.optional.arm64", &isPresent, &size, nil, 0) == 0 && isPresent == 1
  }
}
