# NotebookFlowKit

[![Swift 5.9+](https://img.shields.io/badge/Swift-5.9%2B%20%7C%206.0-orange.svg)](https://swift.org)
[![Platforms](https://img.shields.io/badge/Platforms-iOS%2016%2B%20%7C%20macOS%2013%2B-blue.svg)](Package.swift)
[![Swift Package Manager](https://img.shields.io/badge/SPM-Compatible-brightgreen.svg)](Package.swift)
[![CI](https://github.com/ChiefVenzox/NotebookFlowKit/actions/workflows/ci.yml/badge.svg)](https://github.com/ChiefVenzox/NotebookFlowKit/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-lightgrey.svg)](LICENSE)

**NotebookFlowKit** is a zero-dependency Swift Package for rendering JSON-defined **onboarding, survey, quiz, setup wizard, and learning flows** as native SwiftUI screens on iOS and macOS.

Author a flow in Python, Jupyter, plain JSON, or through any LLM—drop it into Xcode, and render a complete multi-step SwiftUI journey with built-in validation, conditional branching, theming, and typed answer collection.

---

## Try It Immediately in Xcode

Clone or download this repository and explore it right away with **zero configuration**:

```bash
git clone https://github.com/ChiefVenzox/NotebookFlowKit.git
cd NotebookFlowKit
```

1. **Run the iOS & macOS Demo App (`⌘R`)**: Open [`Demo/NotebookFlowDemo.xcodeproj`](Demo/NotebookFlowDemo.xcodeproj), choose **My Mac** or any **iPhone Simulator**, and press **`⌘R`**—no signing team setup required. Explore the **Flow Gallery**, **Live JSON Lab**, and **AI Flow Studio**.
2. **Interact with Xcode Canvas Previews**: Open [`Package.swift`](Package.swift) in Xcode and view [`Sources/NotebookFlowKit/NotebookFlowView.swift`](Sources/NotebookFlowKit/NotebookFlowView.swift) in the Canvas (`⌥⌘↩`).
3. **Read Offline Apple DocC Docs (`⌃⇧⌘D`)**: Press **`⌃⇧⌘D`** (**Product > Build Documentation**) in Xcode to open the full `NotebookFlowKit` documentation catalog, or **Option-click (`⌥`-click)** any symbol for inline Quick Help.

---

## Documentation Hub

Everything you need is organized under [`Docs/`](Docs/README.md) as well as inside Xcode's DocC viewer:

| Guide | Topics Covered |
| --- | --- |
| **[Getting Started & Xcode Guide](Docs/Getting-Started-Xcode.md)** | Running the Demo app, Xcode Canvas `#Preview`s, DocC (`⌃⇧⌘D`), SPM installation, and bundle setup |
| **[JSON Flow Format & Schema](Docs/JSON-Flow-Format.md)** | Screen fields, all 5 screen types + aliases, validation rules, and IDE autocomplete with [`notebook-flow.schema.json`](Schema/notebook-flow.schema.json) |
| **[SwiftUI Usage & Recipes](Docs/SwiftUI-Usage.md)** | `@AppStorage` onboarding sheets, `Bundle.module`, dynamic flow reloading, `Codable` `FlowResult`, and custom UIs |
| **[Conditional Navigation](Docs/Conditional-Navigation.md)** | Linear routing vs. answer-based branching (`choice`, `multiChoice`, `input`) and back-stack history |
| **[Theming & Styling](Docs/Theming.md)** | Built-in presets (`.basic`, `.ocean`, `.forest`, `.warm`) and custom `NotebookFlowTheme` branding |
| **[AI-Generated Flows](Docs/AI-Generated-Flows.md)** | Connecting OpenAI, Anthropic, Gemini, or Ollama via `NotebookFlowLLMProvider` & `NotebookFlowAIGenerator` |
| **[Python & Jupyter Helper](Docs/Python-Jupyter-Helper.md)** | Fluent Python builder ([`Python/notebook_flow.py`](Python/notebook_flow.py)) and starter notebook ([`notebook_flow_quickstart.ipynb`](Examples/notebook_flow_quickstart.ipynb)) |
| **[Complete API Reference](Docs/API-Reference.md)** | Every public Swift & Python type, initializer, property, method, and error enum |
| **[Architecture Overview](Docs/Architecture.md)** | End-to-end data flow diagram, module responsibilities, and Swift 6 `Sendable` / `@MainActor` design |
| **[Testing Guide](Docs/Testing.md)** | Running `swift test`, Xcode `⌘U`, headless `FlowStateManager` tests, and Python unit tests |
| **[Troubleshooting & FAQ](Docs/Troubleshooting-and-FAQ.md)** | Fixing missing bundle files, optional vs. required inputs, SPM rules, and flow resets |

---

## Installation

### Add via Xcode

1. Open **File > Add Package Dependencies…** in Xcode.
2. Enter `https://github.com/ChiefVenzox/NotebookFlowKit.git`.
3. Select **Up to Next Major Version** (`0.1.0`) or **Branch: `main`**, and add `NotebookFlowKit` to your app target.

### Add via `Package.swift`

```swift
dependencies: [
    .package(url: "https://github.com/ChiefVenzox/NotebookFlowKit.git", from: "0.1.0")
    // Or track the main branch directly:
    // .package(url: "https://github.com/ChiefVenzox/NotebookFlowKit.git", branch: "main")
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

---

## Quick Start

### 1. Define a Flow (`starter_flow.json`)

Add `starter_flow.json` to your app target (ensure your app target is checked under **Target Membership** in Xcode):

```json
{
  "$schema": "https://raw.githubusercontent.com/ChiefVenzox/NotebookFlowKit/main/Schema/notebook-flow.schema.json",
  "name": "StarterFlow",
  "screens": [
    {
      "id": "welcome",
      "type": "text",
      "title": "Welcome",
      "subtitle": "Let's personalize your app",
      "next": "goal"
    },
    {
      "id": "goal",
      "type": "choice",
      "title": "What is your goal?",
      "options": ["Focus", "Fitness", "Learning"],
      "next": {
        "Fitness": "fitness_setup",
        "default": "name"
      }
    },
    {
      "id": "fitness_setup",
      "type": "text",
      "title": "Movement Reminders",
      "subtitle": "We'll schedule short active breaks throughout your day.",
      "next": "name"
    },
    {
      "id": "name",
      "type": "input",
      "title": "What should we call you?",
      "placeholder": "Your name",
      "next": "done"
    },
    {
      "id": "done",
      "type": "completion",
      "title": "You're ready",
      "subtitle": "Your setup is complete"
    }
  ]
}
```

### 2. Render in SwiftUI

```swift
import SwiftUI
import NotebookFlowKit

struct OnboardingView: View {
    var body: some View {
        NotebookFlowView(fileName: "starter_flow", theme: .ocean) { result in
            let goal = result.choice("goal")
            let name = result.text("name")
            print("Goal: \(goal ?? "None"), Name: \(name ?? "Guest")")
        }
    }
}
```

You can also build flows directly in Swift without JSON:

```swift
let flow = NotebookFlow(
    name: "QuickFlow",
    screens: [
        FlowScreen(id: "welcome", type: .text, title: "Welcome", next: "topics"),
        FlowScreen(id: "topics", type: .multiChoice, title: "Pick topics", options: ["SwiftUI", "Python"], next: "done"),
        FlowScreen(id: "done", type: .completion, title: "All set!")
    ]
)

NotebookFlowView(flow: flow, theme: .forest, showsProgress: true) { result in
    print(result.choices("topics"))
}
```

---

## Authoring from Python & Jupyter

Use [`Python/notebook_flow.py`](Python/notebook_flow.py) (or open [`Examples/notebook_flow_quickstart.ipynb`](Examples/notebook_flow_quickstart.ipynb)):

```python
from notebook_flow import NotebookFlow

flow = (
    NotebookFlow("StarterFlow")
    .text("welcome", title="Welcome", subtitle="Let's personalize your app", next="goal")
    .choice("goal", title="What is your goal?", options=["Focus", "Fitness", "Learning"], next="name")
    .input("name", title="What should we call you?", placeholder="Your name", next="done")
    .completion("done", title="You're ready", subtitle="Your setup is complete")
)

flow.export("starter_flow.json")  # Validates all IDs and routes automatically before writing
```

---

## AI-Generated Flows (Provider-Agnostic)

Connect any LLM client by conforming to `NotebookFlowLLMProvider`—no third-party AI SDK required:

```swift
struct MyLLMProvider: NotebookFlowLLMProvider {
    func generate(prompt: String) async throws -> String {
        // Call OpenAI, Anthropic, Gemini, Apple Foundation Models, or Ollama
    }
}

let generator = NotebookFlowAIGenerator(provider: MyLLMProvider())
let flow = try await generator.generateFlow(
    from: "Create a short onboarding flow for a personal productivity app."
)
```

---

## Repository Layout

```text
NotebookFlowKit/
├── Package.swift                              # Swift Package manifest (iOS 16+, macOS 13+)
├── Sources/NotebookFlowKit/                   # Core library + Xcode #Preview macros
│   └── NotebookFlowKit.docc/                  # Native Apple DocC documentation catalog
├── Demo/
│   ├── NotebookFlowDemo.xcodeproj             # Ready-to-run iOS & macOS demo app (Cmd+R)
│   └── NotebookFlowDemo/                      # Gallery, Live JSON Lab, and AI Studio
├── Docs/                                      # Full Markdown documentation suite
├── Schema/notebook-flow.schema.json           # JSON Schema (Draft 2020-12) for IDE autocomplete
├── Python/                                    # Fluent Python/Jupyter helper + unit tests
├── Examples/                                  # Sample JSON flows, SwiftUI snippet, and .ipynb
└── Tests/NotebookFlowKitTests/                # Swift unit test suite
```

---

## Running Tests

```bash
# Swift package unit tests
swift test

# Python helper unit tests
python3 -m unittest discover -s Python -v
```

---

## Author & License

Created by [ChiefVenzox](https://github.com/ChiefVenzox) — [www.hnmlabs.com](https://www.hnmlabs.com)

Released under the [MIT License](LICENSE).
