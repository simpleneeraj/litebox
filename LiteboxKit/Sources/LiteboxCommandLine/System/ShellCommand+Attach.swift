import Foundation
import LiteboxCore

extension ShellCommand {
  func replaceThisProgram() throws {
    Interruption.restoreDefaults()
    var noSignals = sigset_t()
    sigemptyset(&noSignals)
    pthread_sigmask(SIG_SETMASK, &noSignals, nil)
    var words: [UnsafeMutablePointer<CChar>?] = ([program] + arguments).map { strdup($0) }
    words.append(nil)
    execv(program, words)
    let reason = String(cString: strerror(errno))
    for word in words { free(word) }
    throw EngineError.commandFailed(command: "exec", reason: reason)
  }
}
