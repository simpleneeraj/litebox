import Foundation
import Testing

@testable import LiteboxCommandLine

struct InterruptionTests {
  @Test(.timeLimit(.minutes(1)), arguments: [SIGHUP, SIGTERM])
  func aRepeatedSignalLetsTheProjectStop(number: Int32) async {
    await #expect(processExitsWith: .exitCode(7)) { [number] in
      try await Interruption.cancelling {
        try await Task.sleep(for: .milliseconds(500))
        kill(getpid(), number)
        try? await Task.sleep(for: .seconds(20))
        guard Task.isCancelled else { exit(1) }
        kill(getpid(), number)
        await Task { try? await Task.sleep(for: .milliseconds(200)) }.value
        exit(7)
      }
    }
  }

  @Test(.timeLimit(.minutes(1))) func aSecondControlCLeavesWithoutWaiting() async {
    await #expect(processExitsWith: .signal(SIGINT)) {
      try await Interruption.cancelling {
        try await Task.sleep(for: .milliseconds(500))
        kill(getpid(), SIGINT)
        try? await Task.sleep(for: .seconds(20))
        kill(getpid(), SIGINT)
        await Task { try? await Task.sleep(for: .seconds(20)) }.value
      }
    }
  }
}
