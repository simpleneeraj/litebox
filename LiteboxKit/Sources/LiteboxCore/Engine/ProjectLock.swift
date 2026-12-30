import Foundation

public struct ProjectLock: Sendable {
  public static let none = ProjectLock(file: nil)

  private let file: Int32?

  private init(file: Int32?) {
    self.file = file
  }

  init(project: Project, support: URL) throws {
    let file = try Self.open("lock", of: project, support: support, options: O_EXLOCK | O_NONBLOCK)
    guard let file else { throw EngineError.projectBusy(project.name) }
    self.init(file: file)
  }

  init(keeping project: Project, support: URL) throws {
    self.init(file: try Self.open("keeper", of: project, support: support, options: O_SHLOCK))
  }

  static func isKept(_ project: Project, support: URL) -> Bool {
    let path = path("keeper", of: project, support: support)
    guard FileManager.default.fileExists(atPath: path) else { return false }
    do {
      let file = try open("keeper", of: project, support: support, options: O_EXLOCK | O_NONBLOCK)
      ProjectLock(file: file).release()
      return file == nil
    } catch {
      return false
    }
  }

  func release() {
    guard let file else { return }
    flock(file, LOCK_UN)
    close(file)
  }

  private static func open(
    _ kind: String, of project: Project, support: URL, options: Int32
  ) throws -> Int32? {
    try FileManager.default.createDirectory(at: support, withIntermediateDirectories: true)
    let path = path(kind, of: project, support: support)
    let file = Foundation.open(path, O_CREAT | O_RDWR | O_CLOEXEC | options, 0o600)
    if file >= 0 { return file }
    guard errno == EWOULDBLOCK else { throw POSIXError(POSIXErrorCode(rawValue: errno) ?? .EIO) }
    return nil
  }

  private static func path(_ kind: String, of project: Project, support: URL) -> String {
    support.appending(path: "\(ProjectNames(project).network).\(kind)").path
  }
}
