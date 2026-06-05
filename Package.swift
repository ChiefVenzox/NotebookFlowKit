// swift-tools-version: 5.9
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
    name: "NotebookFlowKit",
    platforms: [
        .iOS(.v16),
        .macOS(.v13),
    ],
    products: [
        .library(
            name: "NotebookFlowKit",
            targets: ["NotebookFlowKit"]
        ),
    ],
    targets: [
        .target(
            name: "NotebookFlowKit"
        ),
        .testTarget(
            name: "NotebookFlowKitTests",
            dependencies: ["NotebookFlowKit"]
        ),
    ]
)
