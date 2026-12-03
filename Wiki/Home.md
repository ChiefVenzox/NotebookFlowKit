# NotebookFlowKit Wiki

NotebookFlowKit is a lightweight Swift Package that turns JSON-defined flows into native SwiftUI screens on iOS and macOS.

It is designed for onboarding, surveys, quizzes, setup wizards, and learning flows authored outside the app—in Python, Jupyter notebooks, plain JSON, or via an LLM.

> **Browsing in the repository?** See [`Docs/README.md`](../Docs/README.md) for clickable Markdown guides, or open Xcode and press **`⌃⇧⌘D`** (**Product > Build Documentation**) to read the compiled Apple DocC catalog offline.

## Core Idea

1. Define a flow in Python, Jupyter, plain JSON, or through an LLM prompt.
2. Export or decode it as validated JSON.
3. Add the JSON file to an iOS or macOS app bundle (or pass an in-memory `NotebookFlow`).
4. Render it with `NotebookFlowView`.
5. Receive collected answers through a completion callback (`FlowResult`).

```swift
import NotebookFlowKit

NotebookFlowView(fileName: "starter_flow", theme: .ocean) { result in
    print(result.answers)
}
```

## What It Supports

- iOS 16+ & macOS 13+
- Swift Package Manager (Swift 5.9+ / Swift 6 concurrency clean)
- Interactive Demo Xcode Project (`Demo/NotebookFlowDemo.xcodeproj`)
- Native Xcode DocC Documentation (`NotebookFlowKit.docc`) & `#Preview` Canvas macros
- JSON Schema (`Schema/notebook-flow.schema.json`) for IDE autocomplete
- Provider-agnostic AI flow generation (`NotebookFlowAIGenerator`)
- Built-in theme presets (`.basic`, `.ocean`, `.forest`, `.warm`) and custom themes
- Zero external dependencies

## Wiki Pages

- [[Installation]]
- [[JSON Flow Format]]
- [[SwiftUI Usage]]
- [[Conditional Navigation]]
- [[AI Generated Flows]]
- [[Python Jupyter Helper]]
- [[Theming]]
- [[Testing]]
- [[Roadmap]]

## Links

- GitHub profile: [ChiefVenzox](https://github.com/ChiefVenzox)
- Website: [www.hnmlabs.com](https://www.hnmlabs.com)
