// swift-tools-version: 6.2
import PackageDescription

let package = Package(
  name: "LiteboxKit",
  platforms: [.macOS(.v26)],
  products: [
    .library(name: "LiteboxCore", targets: ["LiteboxCore"])
  ],
  targets: [
    .target(name: "LiteboxCore"),
    .testTarget(name: "LiteboxCoreTests", dependencies: ["LiteboxCore"], resources: [.copy("Fixtures")]),
  ]
)
