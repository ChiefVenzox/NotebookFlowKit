# SwiftUI Usage & State Management

Present flows in sheets, full-screen covers, navigation stacks, or custom containers.

## Overview

``NotebookFlowView`` handles screen layout, progress tracking, back-stack history, input validation, and completion callbacks out of the box. When you need full programmatic control—or headless unit testing—you can drive ``FlowStateManager`` directly.

## Presenting Onboarding Once with `@AppStorage`

A common pattern is presenting an onboarding flow in a sheet or full-screen cover until completed:

```swift
import SwiftUI
import NotebookFlowKit

struct RootView: View {
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = false

    var body: some View {
        MainDashboardView()
            .sheet(isPresented: Binding(
                get: { !hasCompletedOnboarding },
                set: { if !$0 { hasCompletedOnboarding = true } }
            )) {
                NotebookFlowView(fileName: "starter_flow", theme: .ocean) { result in
                    // Persist user preferences from `result`
                    hasCompletedOnboarding = true
                }
            }
    }
}
```

## Loading From Custom Bundles (Swift Packages)

When storing JSON resources inside your own Swift Package module (`Resources/`), pass `.module`:

```swift
NotebookFlowView(
    fileName: "starter_flow",
    bundle: .module,
    showsProgress: true
) { result in
    print(result.answers)
}
```

## Reading Answers Safely

``FlowResult`` provides typed helpers alongside raw ``FlowAnswer`` dictionary access:

```swift
NotebookFlowView(fileName: "survey_flow") { result in
    let name: String? = result.text("name")
    let role: String? = result.choice("role")
    let interests: [String] = result.choices("interests")

    // `FlowResult` also conforms to `Codable` for persistence or networking:
    let encoded = try? JSONEncoder().encode(result)
}
```

## Driving Navigation Programmatically

Use ``FlowStateManager`` when building custom UI shells or automated tests:

```swift
@StateObject private var manager = FlowStateManager(flow: myFlow)

// Advance, go back, or reset at any time:
manager.selectChoice("Focus", for: "goal")
manager.advance()
manager.goBack()
manager.reset()
```
