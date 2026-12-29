import Foundation

extension Pipe {
  var chunks: AsyncStream<Data> {
    AsyncStream { continuation in
      fileHandleForReading.readabilityHandler = { handle in
        let data = handle.availableData
        guard !data.isEmpty else {
          handle.readabilityHandler = nil
          continuation.finish()
          return
        }
        continuation.yield(data)
      }
    }
  }

  var text: String {
    get async {
      let data = await chunks.reduce(into: Data()) { $0 += $1 }
      return String(decoding: data, as: UTF8.self)
    }
  }
}
