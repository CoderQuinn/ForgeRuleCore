// swift-tools-version: 5.9
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription
import Foundation

// The existing ForgeRuleCore/ package entry links here so both entry points share
// targets, settings, and resources without moving the source tree.
let sourcePrefix = FileManager.default.fileExists(
    atPath: "\(Context.packageDirectory)/ForgeRuleCore/Sources"
) ? "ForgeRuleCore/" : ""

let package = Package(
    name: "ForgeRuleCore",
    platforms: [
        .iOS(.v15),
        .macOS(.v13),
    ],
    products: [
        .library(
            name: "ForgeRuleCore",
            targets: ["ForgeRuleCore"]
        ),
    ],
    dependencies: [
        .package(url: "https://github.com/CoderQuinn/ForgeBase.git", from: "0.2.1"),
    ],
    targets: [
        .target(
            name: "libmaxminddb",
            path: "\(sourcePrefix)Sources/ForgeRuleCore/GeoMMDB/libmaxminddb",
            sources: [
                "src/data-pool.c",
                "src/maxminddb.c",
            ],
            publicHeadersPath: "include",
            cSettings: [
                .define("MMDB_UINT128_IS_BYTE_ARRAY"),
                .define("PACKAGE_VERSION", to: "\"0.1.0\""),
                .headerSearchPath("src"),
            ]
        ),
        .target(
            name: "GeoMMDBBridge",
            dependencies: ["libmaxminddb"],
            path: "\(sourcePrefix)Sources/ForgeRuleCore/GeoMMDB/GeoMMDBBridge",
            publicHeadersPath: "include",
            cSettings: [
                .define("MMDB_UINT128_IS_BYTE_ARRAY"),
            ]
        ),
        .target(
            name: "ForgeRuleCore",
            dependencies: ["GeoMMDBBridge", "ForgeBase"],
            path: "\(sourcePrefix)Sources/ForgeRuleCore",
            exclude: [
                "GeoMMDB/GeoMMDBBridge",
                "GeoMMDB/libmaxminddb",
            ]
        ),
        .testTarget(
            name: "ForgeRuleCoreTests",
            dependencies: ["ForgeRuleCore", "GeoMMDBBridge", "libmaxminddb"],
            path: "\(sourcePrefix)Tests/ForgeRuleCoreTests",
            resources: [
                .copy("Fixtures"),
            ],
            cSettings: [
                .define("MMDB_UINT128_IS_BYTE_ARRAY"),
            ]
        ),
    ]
)
