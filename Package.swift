// swift-tools-version: 5.9
// The swift-tools-version declares the minimum version of Swift required to build this package.
//
// Xcode Quick Start:
// - Open `Package.swift` in Xcode to build the library, run tests (Cmd+U),
//   inspect SwiftUI Canvas `#Preview` blocks, or build DocC documentation (Ctrl+Shift+Cmd+D).
// - Open `Demo/NotebookFlowDemo.xcodeproj` in Xcode and press Cmd+R to run the
//   interactive iOS & macOS demo app immediately with zero setup.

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
