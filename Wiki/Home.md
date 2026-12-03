# NotebookFlowKit Wiki

NotebookFlowKit is a zero-dependency Swift Package that turns JSON-defined and agent-synthesized flows into native SwiftUI screens on iOS and macOS—powered by **Core ML** and **Apple `FoundationModels`**.

> **Browsing in the repository?** See [`Docs/README.md`](../Docs/README.md) for clickable Markdown guides, including [Flow Agent & Intent Inference](../Docs/Flow-Agent-and-Inference.md) and [Apple Foundation Models & Core ML](../Docs/Foundation-Models-and-CoreML.md), or open Xcode and press **`⌃⇧⌘D`** (**Product > Build Documentation**) to read the compiled Apple DocC catalog offline.

## Core Capabilities

- **Flow Agent & Inference (`NotebookFlowAgent`, `NotebookFlowAgentView`)**: Infers intent from natural language, synthesizes tailored flows, calls registered tools, and deduces post-completion insights (`FlowOutcomeInsight`).
- **Apple Foundation Models (`FoundationModels`)**: Private on-device generation with `LanguageModelSession` and `@Generable` / `@Guide` constrained decoding on iOS 26+ & macOS 26+, plus automatic fallback (`AdaptiveFlowLLMProvider`).
- **Core ML (`NotebookFlowCoreMLRunner`, `OnDeviceFlowDomainClassifier`, `CoreMLRouteResolver`)**: On-device text & tabular model execution, `MLMultiArray` softmax domain classification, and freeform text route resolution.
- **Interactive Demo Xcode Project (`Demo/NotebookFlowDemo.xcodeproj`)**: Run on iOS Simulator or Mac (`⌘R`) with zero signing setup.
- **Native Xcode DocC Documentation (`NotebookFlowKit.docc`) & `#Preview` Canvas macros**.
- **JSON Schema (`Schema/notebook-flow.schema.json`) & Fluent Python/Jupyter Builder (`Python/notebook_flow.py`)**.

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
