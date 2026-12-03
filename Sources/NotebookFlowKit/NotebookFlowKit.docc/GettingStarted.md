# Getting Started with NotebookFlowKit

Add `NotebookFlowKit` to an Xcode project or explore the bundled Demo app in minutes.

## Overview

`NotebookFlowKit` supports **iOS 16+** and **macOS 13+** via Swift Package Manager with zero third-party dependencies.

## Trying the Included Xcode Demo App

If you cloned or downloaded the `NotebookFlowKit` repository:

1. Open `Demo/NotebookFlowDemo.xcodeproj` in Xcode.
2. Select an iPhone Simulator or **My Mac** in the scheme destination menu.
3. Press **Command-R** (`⌘R`) to launch the app immediately.

The demo app includes a **Flow Gallery** (with live theme switching), a **Live JSON Lab** for real-time flow editing and validation, and an **AI Flow Studio** demonstrating ``NotebookFlowAIGenerator``.

## Adding NotebookFlowKit to Your Own Xcode Project

### Using Xcode's Package Manager UI

1. Open your `.xcodeproj` or `.xcworkspace` in Xcode.
2. Choose **File > Add Package Dependencies…**.
3. Paste the repository URL into the search bar:
   ```text
   https://github.com/ChiefVenzox/NotebookFlowKit.git
   ```
4. Select **Up to Next Major Version** (once a release tag is published) or **Branch: `main`**, then click **Add Package**.
5. Check **NotebookFlowKit** and add it to your app target.

### Using `Package.swift`

Add the package dependency and target product:

```swift
dependencies: [
    .package(url: "https://github.com/ChiefVenzox/NotebookFlowKit.git", branch: "main")
],
targets: [
    .target(
        name: "YourApp",
        dependencies: [
            .product(name: "NotebookFlowKit", package: "NotebookFlowKit")
        ]
    )
]
```

## Rendering Your First Flow

1. Create `starter_flow.json` and add it to your app target (verify your app target is checked under **Target Membership** in Xcode's File Inspector):

```json
{
  "name": "StarterFlow",
  "screens": [
    {
      "id": "welcome",
      "type": "text",
      "title": "Welcome",
      "subtitle": "Let's personalize your experience.",
      "next": "goal"
    },
    {
      "id": "goal",
      "type": "choice",
      "title": "What is your primary goal?",
      "options": ["Focus", "Fitness", "Learning"],
      "next": "done"
    },
    {
      "id": "done",
      "type": "completion",
      "title": "You're all set!",
      "subtitle": "Your workspace is ready."
    }
  ]
}
```

2. Render the flow in SwiftUI with ``NotebookFlowView``:

```swift
import SwiftUI
import NotebookFlowKit

struct ContentView: View {
    var body: some View {
        NotebookFlowView(fileName: "starter_flow") { result in
            if let goal = result.choice("goal") {
                print("Selected goal: \(goal)")
            }
        }
    }
}
```
