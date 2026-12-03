# ``NotebookFlowKit``

Render JSON-defined onboarding, survey, quiz, setup wizard, and learning flows as native SwiftUI screens on iOS and macOS.

## Overview

`NotebookFlowKit` lets you author multi-step user journeys outside Swift—in plain JSON, Python scripts, Jupyter notebooks, or through an LLM—and present them with native SwiftUI controls and zero external dependencies.

```swift
import SwiftUI
import NotebookFlowKit

struct OnboardingView: View {
    var body: some View {
        NotebookFlowView(fileName: "starter_flow") { result in
            print("Goal:", result.choice("goal") ?? "Unset")
            print("Name:", result.text("name") ?? "Guest")
        }
    }
}
```

### Explore in Xcode

- **Run the Demo App**: Open `Demo/NotebookFlowDemo.xcodeproj` and press **Command-R** (`⌘R`) on an iPhone Simulator or **My Mac**—no code signing setup required.
- **Live Canvas Previews**: Open `Package.swift` and inspect `Sources/NotebookFlowKit/NotebookFlowView.swift` in the Xcode Canvas.
- **Interactive Documentation**: Press **Control-Shift-Command-D** (`⌃⇧⌘D`) in Xcode at any time to browse these guides and symbol references offline.

## Topics

### Essentials

- <doc:GettingStarted>
- ``NotebookFlowView``
- ``NotebookFlow``
- ``FlowResult``

### Guides & Workflows

- <doc:JSONFlowFormat>
- <doc:SwiftUIUsage>
- <doc:ConditionalNavigation>
- <doc:Theming>
- <doc:AIGeneratedFlows>
- <doc:PythonJupyterWorkflow>
- <doc:Troubleshooting>

### Flow Models

- ``FlowScreen``
- ``FlowScreenType``
- ``FlowAnswer``

### Loading & Validation

- ``NotebookFlowLoader``
- ``NotebookFlowError``

### Navigation & State Management

- ``FlowStateManager``
- ``FlowNavigationEvent``

### Styling

- ``NotebookFlowTheme``

### AI Flow Generation

- ``NotebookFlowAIGenerator``
- ``NotebookFlowLLMProvider``
- ``NotebookFlowPromptBuilder``
- ``NotebookFlowAIError``
