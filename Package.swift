// swift-tools-version: 5.9
import PackageDescription

let package = Package(
  name: "OnishiTyping", platforms: [.macOS(.v14)],
  targets: [
    .executableTarget(name: "OnishiTyping"),
    .testTarget(name: "OnishiTests", dependencies: ["OnishiTyping"]),
  ])
