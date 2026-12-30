// swift-tools-version: 6.2
import PackageDescription

let package = Package(
  name: "LiteboxKit",
  platforms: [.macOS(.v26)],
  products: [
    .library(name: "LiteboxCore", targets: ["LiteboxCore"]),
    .executable(name: "litebox", targets: ["LiteboxCommandLine"]),
  ],
  dependencies: [
    .package(url: "https://github.com/jpsim/Yams", from: "6.4.1"),
    .package(url: "https://github.com/apple/swift-argument-parser", from: "1.8.2"),
  ],
  targets: [
    .target(name: "LiteboxCore", dependencies: ["Yams"]),
    .executableTarget(
      name: "LiteboxCommandLine",
      dependencies: [
        "LiteboxCore", .product(name: "ArgumentParser", package: "swift-argument-parser"),
      ]),
    .target(
      name: "LiteboxTestSupport", dependencies: ["LiteboxCore"], path: "Tests/LiteboxTestSupport"),
    .testTarget(
      name: "LiteboxCoreTests", dependencies: ["LiteboxCore", "LiteboxTestSupport"], resources: [.copy("Fixtures")]),
    .testTarget(name: "LiteboxCommandLineTests", dependencies: ["LiteboxCommandLine", "LiteboxTestSupport"]),
  ]
)
