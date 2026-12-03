# NotebookFlowKit

[![Swift 5.9+](https://img.shields.io/badge/Swift-5.9%2B%20%7C%206.0-orange.svg)](https://swift.org)
[![Platforms](https://img.shields.io/badge/Platforms-iOS%2016%2B%20%7C%20macOS%2013%2B-blue.svg)](Package.swift)
[![On-Device Intelligence](https://img.shields.io/badge/Apple%20Intelligence-FoundationModels%20%2B%20CoreML-purple.svg)](Docs/Foundation-Models-and-CoreML.md)
[![Swift Package Manager](https://img.shields.io/badge/SPM-Compatible-brightgreen.svg)](Package.swift)
[![CI](https://github.com/ChiefVenzox/NotebookFlowKit/actions/workflows/ci.yml/badge.svg)](https://github.com/ChiefVenzox/NotebookFlowKit/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-lightgrey.svg)](LICENSE)

**NotebookFlowKit** is a zero-dependency Swift Package for rendering JSON-defined and agent-synthesized **onboarding, survey, quiz, setup wizard, and learning flows** as native SwiftUI screens—powered by **Core ML**, **Apple Foundation Models (`FoundationModels`)**, and an autonomous **Flow Agent & Inference Engine**.

Author a flow in Python, Jupyter, plain JSON, or simply let users describe what they want in natural language while `NotebookFlowAgent` infers intent, classifies domains via Core ML, synthesizes an adaptive SwiftUI flow, and deduces personalized post-completion insights.

---

## Key Capabilities

- **Flow Agent & Inference Engine (`NotebookFlowAgent` & `NotebookFlowAgentView`)**: Users state what they want in natural language; the agent extracts preferences, classifies domain probabilities with Core ML, consults registered tools (`NotebookFlowAgentTool`), synthesizes a validated branching flow, and deduces post-completion segments & recommended actions (`FlowOutcomeInsight`).
- **Native Apple `FoundationModels` Support**: Uses `SystemLanguageModel.default`, `LanguageModelSession`, and `@Generable` / `@Guide` constrained decoding on iOS 26+ & macOS 26+—with automatic graceful fallback (`AdaptiveFlowLLMProvider` & on-device planner) on older OS versions and simulators.
- **Native Core ML Integration**: Includes a Swift 6 `Sendable` actor (`NotebookFlowCoreMLRunner`) for custom `.mlmodelc` / `.mlpackage` text and tabular classifiers, a zero-setup `OnDeviceFlowDomainClassifier` (`MLMultiArray` + `NLEmbedding`), and `CoreMLRouteResolver` for routing freeform `.input` answers.
- **Jupyter & Python Authoring**: Fluent Python builder ([`Python/notebook_flow.py`](Python/notebook_flow.py)) with structural validation, Jupyter Markdown table previews, and Draft 2020-12 JSON Schema ([`notebook-flow.schema.json`](Schema/notebook-flow.schema.json)).
- **Zero External Dependencies**: Pure Apple system frameworks (`Foundation`, `SwiftUI`, `CoreML`, `NaturalLanguage`, and `FoundationModels` where available).

---

## Try It Immediately in Xcode

Clone or download this repository and explore it right away with **zero configuration**:

```bash
git clone https://github.com/ChiefVenzox/NotebookFlowKit.git
cd NotebookFlowKit
```

1. **Run the iOS & macOS Demo App (`⌘R`)**: Open [`Demo/NotebookFlowDemo.xcodeproj`](Demo/NotebookFlowDemo.xcodeproj), choose **My Mac** or any **iPhone Simulator**, and press **`⌘R`**—no signing team setup required. Explore **Flow Agent**, **Gallery**, **JSON Lab**, and **Models & ML**.
2. **Interact with Xcode Canvas Previews**: Open [`Package.swift`](Package.swift) in Xcode and view [`NotebookFlowView.swift`](Sources/NotebookFlowKit/NotebookFlowView.swift) or [`NotebookFlowAgentView.swift`](Sources/NotebookFlowKit/NotebookFlowAgentView.swift) in the Canvas (`⌥⌘↩`).
3. **Read Offline Apple DocC Docs (`⌃⇧⌘D`)**: Press **`⌃⇧⌘D`** (**Product > Build Documentation**) in Xcode to open the full `NotebookFlowKit` documentation catalog, or **Option-click (`⌥`-click)** any symbol for inline Quick Help.

---

## Documentation Hub

Everything you need is organized under [`Docs/`](Docs/README.md) as well as inside Xcode's DocC viewer:

| Guide | Topics Covered |
| --- | --- |
| **[Getting Started & Xcode Guide](Docs/Getting-Started-Xcode.md)** | Running the Demo app, Xcode Canvas `#Preview`s, DocC (`⌃⇧⌘D`), SPM installation, and bundle setup |
| **[Flow Agent & Intent Inference](Docs/Flow-Agent-and-Inference.md)** | `NotebookFlowAgent`, `NotebookFlowAgentView`, structured intent extraction, custom tools, self-repair, and `FlowOutcomeInsight` |
| **[Apple Foundation Models & Core ML](Docs/Foundation-Models-and-CoreML.md)** | `@Generable` guided generation, `AppleFoundationModelProvider`, `NotebookFlowCoreMLRunner`, `OnDeviceFlowDomainClassifier`, and `CoreMLRouteResolver` |
| **[JSON Flow Format & Schema](Docs/JSON-Flow-Format.md)** | Screen fields, all 5 screen types + aliases, validation rules, and IDE autocomplete with [`notebook-flow.schema.json`](Schema/notebook-flow.schema.json) |
| **[SwiftUI Usage & Recipes](Docs/SwiftUI-Usage.md)** | `@AppStorage` onboarding sheets, `Bundle.module`, `initialAnswers`, `Codable` `FlowResult`, and custom UIs |
| **[Conditional Navigation](Docs/Conditional-Navigation.md)** | Linear routing vs. answer-based branching (`choice`, `multiChoice`, `input`) and back-stack history |
| **[Theming & Styling](Docs/Theming.md)** | Built-in presets (`.basic`, `.ocean`, `.forest`, `.warm`) and custom `NotebookFlowTheme` branding |
| **[AI-Generated Flows (Cloud & Custom LLMs)](Docs/AI-Generated-Flows.md)** | Connecting OpenAI, Anthropic, Gemini, or Ollama via `NotebookFlowLLMProvider` & `NotebookFlowAIGenerator` |
| **[Python & Jupyter Helper](Docs/Python-Jupyter-Helper.md)** | Fluent Python builder ([`Python/notebook_flow.py`](Python/notebook_flow.py)) and starter notebook ([`notebook_flow_quickstart.ipynb`](Examples/notebook_flow_quickstart.ipynb)) |
| **[Complete API Reference](Docs/API-Reference.md)** | Every public Swift & Python type, initializer, property, method, and error enum |
| **[Architecture Overview](Docs/Architecture.md)** | End-to-end data flow diagram, agent pipeline, and Swift 6 `Sendable` / `@MainActor` design |
| **[Testing Guide](Docs/Testing.md)** | Running `swift test`, Xcode `⌘U`, headless `FlowStateManager` & agent tests, and Python unit tests |
| **[Troubleshooting & FAQ](Docs/Troubleshooting-and-FAQ.md)** | Fixing missing bundle files, Apple Intelligence availability states, SPM rules, and flow resets |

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

### 1. Natural-Language Flow Agent (`NotebookFlowAgentView` & `NotebookFlowAgent`)

Let users state what they want in plain English—the agent infers their intent, synthesizes a personalized flow, and deduces outcome recommendations:

```swift
import SwiftUI
import NotebookFlowKit

struct SmartOnboardingView: View {
    var body: some View {
        NotebookFlowAgentView { session in
            print("Inferred Intent:", session.plan.inference.inferredIntent)
            print("Core ML Domain:", session.plan.inference.domain.displayTitle)
            print("Predicted Segment:", session.outcome.predictedSegment)
            print("Next Actions:", session.outcome.recommendedActions)
        }
    }
}
```

Or run inference and planning programmatically:

```swift
let agent = NotebookFlowAgent()
let plan = try await agent.planFlow(
    for: "I want a 15-minute daily SwiftUI and Python study plan for an intermediate developer named Deniz."
)
// plan.inference.domain == .learning
// plan.inference.extractedAnswers["level"] == .choice("Intermediate")
```

### 2. Apple Foundation Models & Core ML

```swift
// Check on-device Apple Intelligence availability (iOS 26+ / macOS 26+):
if #available(iOS 26.0, macOS 26.0, *),
   NotebookFlowFoundationModel.currentAvailability.isAvailable {
    let generator = NotebookFlowAIGenerator.appleFoundationModels()
    let flow = try await generator.generateFlow(from: "Create a 4-step mindfulness check-in.")
}

// Classify prompts or FlowResult payloads with Core ML:
let classifier = OnDeviceFlowDomainClassifier()
let prediction = try await classifier.predict(text: "Customer NPS satisfaction questionnaire")
// prediction.label == "survey"

// Or load your own Create ML / Core ML .mlmodelc bundle resource:
let customModel = try NotebookFlowCoreMLRunner(modelName: "ChurnClassifier", bundle: .main)
let score = try await customModel.predict(result: completedFlowResult)
```

### 3. Static JSON Flow (`starter_flow.json`)

Add `starter_flow.json` to your app target and render with `NotebookFlowView`:

```swift
import SwiftUI
import NotebookFlowKit

struct OnboardingView: View {
    var body: some View {
        NotebookFlowView(fileName: "starter_flow", theme: .ocean) { result in
            print("Goal:", result.choice("goal") ?? "None")
            print("Name:", result.text("name") ?? "Guest")
        }
    }
}
```

### 4. Python & Jupyter Export

```python
from notebook_flow import NotebookFlow

flow = (
    NotebookFlow("StarterFlow")
    .text("welcome", title="Welcome", subtitle="Let's personalize your app", next="goal")
    .choice("goal", title="What is your goal?", options=["Focus", "Fitness", "Learning"], next="name")
    .input("name", title="What should we call you?", placeholder="Your name", next="done")
    .completion("done", title="You're ready", subtitle="Your setup is complete")
)

flow.export("starter_flow.json")
```

---

## Repository Layout

```text
NotebookFlowKit/
├── Package.swift                              # Swift Package manifest (iOS 16+, macOS 13+)
├── Sources/NotebookFlowKit/
│   ├── NotebookFlow.swift                     # Core Codable flow, screen, answer, and result models
│   ├── NotebookFlowLoader.swift               # Bundle/JSON loader & graph validator
│   ├── FlowStateManager.swift                 # @MainActor navigation & back-stack engine
│   ├── NotebookFlowView.swift                 # Adaptive SwiftUI renderer + Xcode #Preview macros
│   ├── NotebookFlowTheme.swift                # Built-in presets (.basic, .ocean, .forest, .warm)
│   ├── NotebookFlowCoreML.swift               # Core ML actor runner, classifier, and route resolver
│   ├── NotebookFlowFoundationModels.swift     # Apple FoundationModels (@Generable & LanguageModelSession)
│   ├── NotebookFlowAgent.swift                # Multi-stage reasoning, tool-calling & inference agent
│   ├── NotebookFlowAgentView.swift            # Interactive SwiftUI agent view
│   ├── NotebookFlowAI.swift                   # Provider-agnostic LLM interface & JSON cleaner
│   └── NotebookFlowKit.docc/                  # Native Apple DocC documentation catalog
├── Demo/
│   ├── NotebookFlowDemo.xcodeproj             # Ready-to-run iOS & macOS demo app (Cmd+R)
│   └── NotebookFlowDemo/                      # Flow Agent, Gallery, JSON Lab & Models/ML Studio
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
