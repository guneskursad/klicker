// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Klicker",
    platforms: [.macOS(.v14)],
    products: [.library(name: "KlickerCore", targets: ["KlickerCore"])],
    targets: [
        .target(name: "KlickerCore"),
        .executableTarget(name: "Klicker", dependencies: ["KlickerCore"]),
        .executableTarget(name: "KlickerChecks", dependencies: ["KlickerCore"]),
    ]
)
