// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "AppleTunel",
    defaultLocalization: "tr",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .library(name: "AppleTunelCore", targets: ["AppleTunelCore"]),
        .executable(name: "AppleTunel", targets: ["AppleTunel"]),
        .executable(name: "AppleTunelHelper", targets: ["AppleTunelHelper"]),
        .executable(name: "AppleTunelProxy", targets: ["AppleTunelProxy"])
    ],
    targets: [
        .target(
            name: "AppleTunelCore",
            path: "Packages/AppleTunelCore/Sources/AppleTunelCore"
        ),
        .executableTarget(
            name: "AppleTunel",
            dependencies: ["AppleTunelCore"],
            path: "App/AppleTunel",
            exclude: ["Info.plist", "AppleTunel.entitlements"],
            linkerSettings: [
                .linkedFramework("SwiftUI"),
                .linkedFramework("AppKit"),
                .linkedFramework("NetworkExtension"),
                .linkedFramework("SystemExtensions")
            ]
        ),
        .executableTarget(
            name: "AppleTunelHelper",
            dependencies: ["AppleTunelCore"],
            path: "App/AppleTunelHelper",
            exclude: ["Info.plist", "app.appletunel.helper.plist"]
        ),
        .executableTarget(
            name: "AppleTunelProxy",
            dependencies: ["AppleTunelCore"],
            path: "App/AppleTunelProxy",
            exclude: ["Info.plist", "AppleTunelProxy.entitlements"],
            linkerSettings: [
                .linkedFramework("NetworkExtension"),
                .linkedFramework("Network")
            ]
        ),
        .testTarget(
            name: "AppleTunelCoreTests",
            dependencies: ["AppleTunelCore"],
            path: "Packages/AppleTunelCore/Tests/AppleTunelCoreTests"
        )
    ]
)
