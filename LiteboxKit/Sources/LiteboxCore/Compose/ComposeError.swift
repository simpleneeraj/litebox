import Foundation

public enum ComposeError: Error, Equatable {
  case noFile(folder: String)
  case unreadable(reason: String)
  case invalid(line: Int, reason: String)
  case circular([String])
  case missingVariable(name: String, message: String)
  case missingEnvFile(String)
}

extension ComposeError: LocalizedError {
  public var errorDescription: String? {
    switch self {
    case .noFile: "There is no compose.yaml in this folder"
    case .unreadable: "The Compose file can’t be read"
    case .invalid(let line, _): "Line \(line) of the Compose file can’t be used"
    case .circular: "These services wait for each other"
    case .missingVariable(let name, _): "\(name) has no value"
    case .missingEnvFile: "An environment file is missing"
    }
  }

  public var failureReason: String? {
    switch self {
    case .noFile(let folder): "\(Product.name) looked in \(folder)."
    case .unreadable(let reason): reason
    case .invalid(_, let reason): reason
    case .circular(let names): names.joined(separator: " → ")
    case .missingVariable(_, let message): message.isEmpty ? "The Compose file needs it." : message
    case .missingEnvFile(let path): "The Compose file asks for \(path)."
    }
  }

  public var recoverySuggestion: String? {
    switch self {
    case .noFile: "Choose a folder that has a compose.yaml or docker-compose.yml file."
    case .unreadable: "Check the file and its permissions, then open the folder again."
    case .invalid: "Change that line, then open the folder again."
    case .circular: "Remove one of the depends_on entries, then try again."
    case .missingVariable: "Add it to the .env file next to the Compose file, then try again."
    case .missingEnvFile: "Create the file or remove it from env_file, then try again."
    }
  }
}
