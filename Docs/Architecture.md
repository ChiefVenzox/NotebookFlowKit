# Architecture Overview

NotebookFlowKit is structured as a small, layered Swift Package with zero external dependencies and clean separation between data models, validation, state management, and SwiftUI presentation.

## End-to-End Data Flow

```mermaid
flowchart LR
    subgraph Authoring["Authoring Sources"]
        PY["Python / Jupyter\n(notebook_flow.py)"]
        JSON["Static JSON\n(App Bundle / String)"]
        LLM["LLM Provider\n(NotebookFlowLLMProvider)"]
    end

    PY -->|"export()"| JSON
    JSON -->|"NotebookFlowLoader"| MODEL["NotebookFlow\n(Validated Value Type)"]
    LLM -->|"NotebookFlowAIGenerator"| MODEL

    MODEL --> STATE["FlowStateManager\n(@MainActor ObservableObject)"]
    STATE --> VIEW["NotebookFlowView\n(Native SwiftUI)"]
    THEME["NotebookFlowTheme"] --> VIEW
    VIEW -->|"onComplete"| RESULT["FlowResult\n(Codable Answers)"]
```

---

## Module Breakdown (`Sources/NotebookFlowKit/`)

| File | Responsibility |
| --- | --- |
| `NotebookFlow.swift` | Pure value types (`NotebookFlow`, `FlowScreen`, `FlowScreenType`, `FlowAnswer`, `FlowResult`), custom JSON alias decoding, and conditional route evaluation. |
| `NotebookFlowLoader.swift` | Stateless `Sendable` loader (`NotebookFlowLoader`), `Bundle` resource lookup (including folder subdirectories), and structural graph validation (`NotebookFlow.validate()`). |
| `FlowStateManager.swift` | `@MainActor` `ObservableObject` state machine driving step progression, history back-stack, `canAdvance` gating, dynamic flow reloading, and answer storage. |
| `NotebookFlowView.swift` | Adaptive iOS/macOS SwiftUI renderer using `ViewThatFits` for automatic scrolling on compact screens, accessibility traits/labels, and Xcode Canvas `#Preview` blocks. |
| `NotebookFlowTheme.swift` | Cross-platform (`UIKit` / `AppKit`) adaptive system color defaults and theme presets. |
| `NotebookFlowAI.swift` | Provider-agnostic LLM prompt builder, Markdown JSON fence cleaner, and validated flow generator. |
| `NotebookFlowKit.docc/` | Compiled Apple DocC catalog providing offline guides and API docs inside Xcode. |

---

## Swift 6 Concurrency Design

- **Value & Loader Types (`Sendable`)**: `NotebookFlow`, `FlowScreen`, `FlowScreenType`, `FlowAnswer`, `FlowResult`, `NotebookFlowLoader`, `NotebookFlowTheme`, `NotebookFlowPromptBuilder`, `NotebookFlowAIGenerator`, and `NotebookFlowLLMProvider` all conform to `Sendable` without `@unchecked` escapes. Decoding and AI generation can run safely off the main actor.
- **UI State (`@MainActor`)**: `FlowStateManager` is isolated to `@MainActor`, guaranteeing thread-safe `@Published` updates for SwiftUI views while keeping navigation tests deterministic.
