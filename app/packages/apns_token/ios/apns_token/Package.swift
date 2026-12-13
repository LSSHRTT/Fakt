// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "apns_token",
    platforms: [
        .iOS("13.0")
    ],
    products: [
        .library(name: "apns-token", targets: ["apns_token"])
    ],
    dependencies: [
        .package(name: "FlutterFramework", path: "../FlutterFramework")
    ],
    targets: [
        .target(
            name: "apns_token",
            dependencies: [
                .product(name: "FlutterFramework", package: "FlutterFramework")
            ]
        )
    ]
)
