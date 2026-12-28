// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "MusicTheory",
    platforms: [.iOS(.v26), .macOS(.v26)],
    products: [
        .library(name: "MusicTheory", targets: ["MusicTheory"])
    ],
    targets: [
        .target(name: "MusicTheory"),
        .testTarget(name: "MusicTheoryTests", dependencies: ["MusicTheory"]),
    ]
)
