import Foundation

public enum ImageError: Error, Equatable {
  case unreachable(registry: String)
  case rateLimited(registry: String)
  case privateOrMissing(image: String, registry: String)
  case platformMissing(image: String, wanted: Platform?)

  init?(reason: String, image: String?, platform: Platform? = nil) {
    let request = RegistryRequest(reason: reason)
    let registry = request?.registry ?? image.map(RegistryRequest.registry) ?? "The registry"
    switch request?.status {
    case 429: self = .rateLimited(registry: registry)
    case 401, 403, 404:
      self = .privateOrMissing(image: image ?? request?.image ?? "An image", registry: registry)
    case _ where Self.saysPlatformIsMissing(reason):
      self = .platformMissing(image: image ?? "An image", wanted: platform)
    default:
      guard Self.saysUnreachable(reason) else { return nil }
      self = .unreachable(registry: registry)
    }
  }

  static func saysPlatformIsMissing(_ reason: String) -> Bool {
    ["unsupported platform", "does not support required platforms", "unsupported: \"platform"]
      .contains(where: reason.contains)
  }

  private static func saysUnreachable(_ reason: String) -> Bool {
    let networkErrors = [ENETDOWN, ENETUNREACH, ECONNRESET, ETIMEDOUT, ECONNREFUSED, EHOSTDOWN, EHOSTUNREACH]
    let texts =
      networkErrors.map { "POSIXErrorCode(rawValue: \($0))" } + [
        "failed to resolve either repository hostname", "HTTPClientError.connectTimeout",
        "HTTPClientError.readTimeout", "HTTPClientError.remoteConnectionClosed",
      ]
    return texts.contains(where: reason.contains)
  }
}

extension ImageError: LocalizedError {
  public var errorDescription: String? {
    switch self {
    case .unreachable(let registry): "\(registry) can’t be reached"
    case .rateLimited(let registry): "\(registry) has paused your downloads"
    case .privateOrMissing(let image, _): "\(image) is private or doesn’t exist"
    case .platformMissing(let image, .some(let wanted)): "\(image) has no \(wanted.rawValue) version"
    case .platformMissing(let image, nil): "\(image) has no version this Mac can run"
    }
  }

  public var failureReason: String? {
    switch self {
    case .unreachable: "An image must be downloaded first, and this Mac may be offline."
    case .rateLimited: "It limits how many images you can download in a few hours."
    case .privateOrMissing(_, let registry): "\(registry) didn’t give access to it."
    case .platformMissing(_, .some): "The platform line in the Compose file asks for that version."
    case .platformMissing(_, nil): "It has neither a linux/arm64 nor a linux/amd64 version."
    }
  }

  public var recoverySuggestion: String? {
    switch self {
    case .unreachable: "Check your internet connection and the image’s address, then try again."
    case .rateLimited(let registry):
      "Wait a few hours, or run container registry login \(registry) in Terminal, then try again."
    case .privateOrMissing(_, let registry):
      "Check its name and tag. If it’s private, run container registry login \(registry) in Terminal, then try again."
    case .platformMissing(_, .some): "Remove or change the platform line, then try again."
    case .platformMissing(_, nil): "Choose another image or tag, then try again."
    }
  }
}
