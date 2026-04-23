// swift-tools-version: 6.3
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
    name: "WidgetsForBinance",
    platforms: [
        .macOS(.v14)
    ],
    dependencies: [
        .package(url: "https://github.com/sindresorhus/Defaults.git", from: "9.0.8"),
        .package(url: "https://github.com/Ponyboy47/Cron-Swift.git", from: "2.3.0"),
        .package(url: "https://github.com/yannickl/DynamicColor.git", branch: "master"),
        .package(url: "https://github.com/firebase/firebase-ios-sdk.git", from: "12.12.1"),
        .package(url: "https://github.com/hmlongco/Factory.git", from: "2.5.3")
    ],
    targets: [
        .executableTarget(
            name: "WidgetsForBinance",
            dependencies: [
                .product(name: "Defaults", package: "Defaults"),
                .product(name: "Cron", package: "Cron-Swift"),
                .product(name: "DynamicColor", package: "DynamicColor"),
                .product(name: "FirebaseCrashlytics", package: "firebase-ios-sdk"),
                .product(name: "FirebaseCore", package: "firebase-ios-sdk"),
                .product(name: "FactoryKit", package: "Factory")
            ]
        ),
        .testTarget(
            name: "WidgetsForBinanceTests",
            dependencies: ["WidgetsForBinance"]
        ),
    ],
    swiftLanguageModes: [.v6]
)
