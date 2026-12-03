# Installation

NotebookFlowKit is distributed as a zero-dependency Swift Package and also includes a ready-to-run Demo Xcode project.

## Requirements

- Xcode 15+ / Xcode 16+
- iOS 16+
- macOS 13+
- SwiftUI

## Try the Included Demo App in Xcode

Clone the repository and open `Demo/NotebookFlowDemo.xcodeproj` in Xcode, choose **My Mac** or an **iPhone Simulator**, and press **`⌘R`**—no signing team configuration is required.

## Add With Xcode

1. Open your app project in Xcode.
2. Choose **File > Add Package Dependencies…**.
3. Enter the repository URL:

```text
https://github.com/ChiefVenzox/NotebookFlowKit.git
```

4. Choose **Up to Next Major Version** (`0.1.0`) or **Branch: `main`**, then add the `NotebookFlowKit` product to your app target.

## Add With Package.swift

```swift
dependencies: [
    .package(url: "https://github.com/ChiefVenzox/NotebookFlowKit.git", from: "0.1.0")
    // Or track the latest main branch:
    // .package(url: "https://github.com/ChiefVenzox/NotebookFlowKit.git", branch: "main")
]
```

Then add the product to your target:

```swift
.target(
    name: "YourApp",
    dependencies: [
        .product(name: "NotebookFlowKit", package: "NotebookFlowKit")
    ]
)
```

## Add JSON Files To Your App

Add your `.json` flow file (such as `starter_flow.json`) to your Xcode project and verify your app target is checked under **Target Membership** in the File Inspector (`⌥⌘1`).

```swift
NotebookFlowView(fileName: "starter_flow") { result in
    print(result.answers)
}
```

The `.json` extension is optional when loading by file name.
