// swift-tools-version:5.9
import PackageDescription

/// 生活 App、服务端、紫律共用的数据模型与 API 客户端
let package = Package(
    name: "ZiJiaKit",
    platforms: [.iOS(.v17), .macOS(.v13), .watchOS(.v10)],
    products: [.library(name: "ZiJiaKit", targets: ["ZiJiaKit"])],
    targets: [
        .target(name: "ZiJiaKit"),
        .testTarget(name: "ZiJiaKitTests", dependencies: ["ZiJiaKit"]),
    ]
)
