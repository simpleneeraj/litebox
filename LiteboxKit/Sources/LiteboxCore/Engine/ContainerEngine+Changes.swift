import Foundation

extension ContainerEngine {
  public func changes() -> AsyncStream<ProjectChanges> {
    try? FileManager.default.createDirectory(at: support, withIntermediateDirectories: true)
    let paths = FolderEvents.paths(in: [support, toolSupport.appending(path: "containers")])
    return AsyncStream { continuation in
      let reading = Task {
        for await paths in paths {
          let changes = ProjectChanges(paths: paths)
          if !changes.isEmpty { continuation.yield(changes) }
        }
        continuation.finish()
      }
      continuation.onTermination = { _ in reading.cancel() }
    }
  }

  public func keepRunning(_ project: Project) throws -> ProjectLock {
    try ProjectLock(keeping: project, support: support)
  }

  public func isKeptRunning(_ project: Project) -> Bool {
    ProjectLock.isKept(project, support: support)
  }
}
