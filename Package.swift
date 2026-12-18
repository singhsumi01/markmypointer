// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "MarkMyPointer",
    platforms: [.macOS(.v13)],
    targets: [
        .executableTarget(name: "MarkMyPointer", path: "Sources/MarkMyPointer")
    ]
)
