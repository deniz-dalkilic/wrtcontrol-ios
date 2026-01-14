// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "WRTControlKit",
    platforms: [
        .iOS(.v16),
        .macOS(.v13)
    ],
    products: [
        .library(name: "WRTControlKit", targets: ["WRTControlKit"])
    ],
    targets: [
        .target(
            name: "WRTControlKit",
            dependencies: []
        ),
        .testTarget(
            name: "WRTControlKitTests",
            dependencies: ["WRTControlKit"]
        )
    ]
)
