// swift-tools-version: 5.9
import PackageDescription
// No FlutterFramework dependency: the core also runs under DartNative.

let package = Package(
    name: "nitro_type_coverage",
    platforms: [.macOS(.v10_15)],
    products: [
        .library(name: "nitro-type-coverage", targets: ["nitro_type_coverage"]),
    ],
  targets: [
      .target(
        name: "TcSecondCpp",
        dependencies: [
          "NitroTypeCoverageCpp",
        ],
        path: "Sources/TcSecondCpp",
        publicHeadersPath: "include",
        cxxSettings: [
          .headerSearchPath("include"),
          .unsafeFlags(["-std=c++17"])
        ]
      ),
        // C/C++ bridge — SPM requires Swift and C++ in separate targets.
        // nitro headers (nitro.h, dart_api_dl.h …) are copied into include/
        // by `nitrogen link`, so no extra header search path is needed.
        .target(
            name: "NitroTypeCoverageCpp",
            path: "Sources/NitroTypeCoverageCpp",
            publicHeadersPath: "include",
            cxxSettings: [
                .headerSearchPath("include"),
                .unsafeFlags(["-std=c++17"])
            ]
        ),
        // Swift implementation + generated bridge.
        .target(
            name: "nitro_type_coverage",
            dependencies: [
              "TcSecondCpp",
                "NitroTypeCoverageCpp",
            ],
            path: "Sources/NitroTypeCoverage"
        ),
    ]
)
