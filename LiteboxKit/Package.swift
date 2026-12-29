// swift-tools-version: 6.2
import PackageDescription

let package = Package(
  name: "LiteboxKit",
  platforms: [.macOS(.v26)],
  products: [
    .library(name: "LiteboxCore", targets: ["LiteboxCore"])
  ],
  dependencies: [
    .package(url: "https://github.com/jpsim/Yams", from: "6.4.1")
  ],
  targets: [
    .target(name: "LiteboxCore", dependencies: ["Yams"]),
    .testTarget(
      name: "LiteboxCoreTests", dependencies: ["LiteboxCore"], resources: [.copy("Fixtures")]),
  ]
)
