import ArgumentParser
import Foundation
import LiteboxCore

struct OpenCommand: ProjectCommand {
  static let configuration = CommandConfiguration(
    commandName: "open", abstract: "Open the site in the browser.")

  @Argument(help: "The service. Without it, the project's website.") var service: String?
  @OptionGroup var options: ProjectOptions

  func perform(in context: CommandContext) async throws {
    let compose = try options.read().project
    let chosen = try service.map(compose.requiredService)
    let engine = try await context.runningEngine()
    let project = try await engine.withSavedPorts(compose)
    let site = try website(chosen, in: project)
    let running = try await engine.runningServices(of: project)
    guard running.contains(site.service.name) else {
      throw EngineError.notRunning(service: site.service.name)
    }
    guard context.openInBrowser(site.address) else {
      throw ServiceFailure(
        "The browser didn’t open", why: "macOS found no app for \(site.address.absoluteString).",
        nextStep: "Open that address yourself.")
    }
    context.terminal.note("Opened \(site.address.absoluteString)")
  }

  private func website(
    _ chosen: Service?, in project: Project
  ) throws -> (service: Service, address: URL) {
    guard let service = chosen.flatMap({ project.service($0.id) }) ?? project.website else {
      throw ServiceFailure(
        "\(project.name) has no website to open",
        why: "No service that looks like one opens a port on this Mac.",
        nextStep: "Name the service, such as litebox open api, or add ports to it in the Compose file.")
    }
    guard let address = service.addressFromMac.flatMap(URL.init), address.scheme == "http" else {
      throw ServiceFailure(
        "\(service.name) can’t be opened in a browser", why: "It has no web address on this Mac.",
        nextStep: "Add ports to it in the Compose file, or choose another service.")
    }
    return (service, address)
  }
}
