import Foundation

public struct ProjectLock: Sendable {
  public static let none = ProjectLock(file: nil)

  private let file: Int32?

  private init(file: Int32?) {
    self.file = file
  }

  init(project: Project, support: URL) throws {
    try FileManager.default.createDirectory(at: support, withIntermediateDirectories: true)
    let path = support.appending(path: "\(ProjectNames(project).network).lock").path
    let file = open(path, O_CREAT | O_RDWR | O_EXLOCK | O_NONBLOCK | O_CLOEXEC, 0o600)
    guard file >= 0 else {
      guard errno == EWOULDBLOCK else { throw POSIXError(POSIXErrorCode(rawValue: errno) ?? .EIO) }
      throw EngineError.projectBusy(project.name)
    }
    self.init(file: file)
  }

  func release() {
    file.map { _ = close($0) }
  }
}
