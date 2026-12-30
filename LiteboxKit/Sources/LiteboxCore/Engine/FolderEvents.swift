import CoreServices
import Foundation

enum FolderEvents {
  private static let delay: CFTimeInterval = 0.3
  private static let flags = UInt32(kFSEventStreamCreateFlagUseCFTypes | kFSEventStreamCreateFlagFileEvents)
  private static let queue = DispatchQueue(label: "litebox.folder-events")

  static func paths(in folders: [URL]) -> AsyncStream<[String]> {
    AsyncStream { continuation in
      let listener = Unmanaged.passRetained(Listener(continuation))
      var context = FSEventStreamContext()
      context.info = listener.toOpaque()
      let start = FSEventStreamEventId(kFSEventStreamEventIdSinceNow)
      guard
        let events = FSEventStreamCreate(
          nil, report, &context, folders.map(\.path) as CFArray, start, delay, flags)
      else {
        listener.release()
        continuation.finish()
        return
      }
      FSEventStreamSetDispatchQueue(events, queue)
      FSEventStreamStart(events)
      nonisolated(unsafe) let running = (events: events, listener: listener)
      continuation.onTermination = { _ in
        queue.async {
          FSEventStreamStop(running.events)
          FSEventStreamInvalidate(running.events)
          FSEventStreamRelease(running.events)
          running.listener.release()
        }
      }
    }
  }

  private static let report: FSEventStreamCallback = { _, info, _, paths, _, _ in
    guard let info, let paths = Unmanaged<CFArray>.fromOpaque(paths).takeUnretainedValue() as? [String]
    else { return }
    Unmanaged<Listener>.fromOpaque(info).takeUnretainedValue().continuation.yield(paths)
  }
}

private final class Listener {
  let continuation: AsyncStream<[String]>.Continuation

  init(_ continuation: AsyncStream<[String]>.Continuation) {
    self.continuation = continuation
  }
}
