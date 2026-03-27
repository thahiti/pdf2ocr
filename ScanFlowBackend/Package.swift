// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "ScanFlowBackend",
    platforms: [.macOS(.v14)],
    products: [
        .executable(name: "scanflow-backend", targets: ["ScanFlowBackend"]),
    ],
    dependencies: [
        .package(url: "https://github.com/apple/swift-argument-parser", from: "1.3.0"),
        .package(url: "https://github.com/apple/swift-log", from: "1.5.0"),
    ],
    targets: [
        .executableTarget(
            name: "ScanFlowBackend",
            dependencies: [
                .product(name: "ArgumentParser", package: "swift-argument-parser"),
                .product(name: "Logging", package: "swift-log"),
            ],
            swiftSettings: [
                .enableUpcomingFeature("StrictConcurrency"),
            ]
        ),
        .testTarget(
            name: "ScanFlowBackendTests",
            dependencies: ["ScanFlowBackend"],
            resources: [
                .copy("Fixtures"),
            ]
        ),
    ]
)
