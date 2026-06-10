// swift-tools-version: 5.8
import PackageDescription

let package = Package(
    name: "TodoDesktop",
    platforms: [.macOS(.v13)],
    products: [
        .executable(name: "TodoDesktop", targets: ["TodoApp"]),
        .library(name: "TodoCore", targets: ["TodoCore"])
    ],
    targets: [
        .executableTarget(name: "TodoApp", dependencies: ["TodoCore"]),
        .target(name: "TodoCore"),
        .testTarget(name: "TodoCoreTests", dependencies: ["TodoCore"])
    ]
)
