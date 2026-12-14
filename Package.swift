// swift-tools-version: 5.8
import PackageDescription

let package = Package(
    name: "CleanUninstall",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .executable(name: "CleanUninstall", targets: ["CleanUninstall"])
    ],
    targets: [
        .executableTarget(
            name: "CleanUninstall",
            path: "Sources/CleanUninstall"
        ),
        .testTarget(
            name: "CleanUninstallTests",
            dependencies: ["CleanUninstall"],
            path: "Tests/CleanUninstallTests"
        )
    ]
)
