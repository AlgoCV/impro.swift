// swift-tools-version: 6.0

import Foundation
import PackageDescription

let packageDirectory = URL(fileURLWithPath: #filePath).deletingLastPathComponent().path

// The prebuilt, desktop-only C binaries are vendored as the `impro.c` git
// submodule, laid out as `impro.c/lib/<os>-<arch>/libimpro.a`. `IMPRO_LIB_DIR`
// overrides the directory that contains `libimpro.a` (e.g. a `zig build`
// output during development).
let targetSubdir: String
#if os(macOS)
    #if arch(arm64)
        targetSubdir = "macos-aarch64"
    #else
        targetSubdir = "macos-x86_64"
    #endif
#elseif os(Linux)
    #if arch(arm64)
        targetSubdir = "linux-aarch64"
    #else
        targetSubdir = "linux-x86_64"
    #endif
#elseif os(Windows)
    targetSubdir = "windows-x86_64"
#else
    targetSubdir = "macos-aarch64"
#endif

let libDir =
    ProcessInfo.processInfo.environment["IMPRO_LIB_DIR"]
    ?? "\(packageDirectory)/impro.c/lib/\(targetSubdir)"

let package = Package(
    name: "ImPro",
    products: [
        .library(name: "ImPro", targets: ["ImPro"]),
        .executable(name: "ImProSmokeTests", targets: ["ImProSmokeTests"]),
    ],
    targets: [
        .systemLibrary(
            name: "CImPro",
            path: "Sources/CImPro"
        ),
        .target(
            name: "ImPro",
            dependencies: ["CImPro"],
            linkerSettings: [
                .unsafeFlags(["-L\(libDir)"]),
                .linkedLibrary("impro"),
            ]
        ),
        .target(
            name: "ImProCheckSupport",
            dependencies: ["ImPro"],
            path: "Tests/ImProCheckSupport"
        ),
        .executableTarget(
            name: "ImProSmokeTests",
            dependencies: ["ImProCheckSupport"],
            path: "Tests/ImProSmokeTests"
        ),
        .testTarget(
            name: "ImProTests",
            dependencies: ["ImProCheckSupport"]
        ),
    ]
)
