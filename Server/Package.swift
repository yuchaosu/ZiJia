// swift-tools-version:5.9
import PackageDescription

/// 跑在 Mac mini 上的紫家服务端：菜谱、点菜、花销，紫律从这里同步菜谱
let package = Package(
    name: "ZiJiaServer",
    platforms: [.macOS(.v13)],
    dependencies: [
        .package(path: "../Packages/ZiJiaKit"),
        .package(url: "https://github.com/vapor/vapor.git", from: "4.99.0"),
        .package(url: "https://github.com/vapor/fluent.git", from: "4.11.0"),
        .package(url: "https://github.com/vapor/fluent-sqlite-driver.git", from: "4.7.0"),
    ],
    targets: [
        .executableTarget(
            name: "ZiJiaServer",
            dependencies: [
                .product(name: "ZiJiaKit", package: "ZiJiaKit"),
                .product(name: "Vapor", package: "vapor"),
                .product(name: "Fluent", package: "fluent"),
                .product(name: "FluentSQLiteDriver", package: "fluent-sqlite-driver"),
            ]
        ),
        .testTarget(
            name: "ZiJiaServerTests",
            dependencies: [
                .target(name: "ZiJiaServer"),
                .product(name: "XCTVapor", package: "vapor"),
            ]
        ),
    ]
)
