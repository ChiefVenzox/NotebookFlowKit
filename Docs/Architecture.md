# Architecture Overview

NotebookFlowKit is structured as a modular, zero-dependency Swift Package combining declarative JSON/Python flows with on-device **Core ML**, **Apple `FoundationModels`**, and an autonomous **Flow Agent** engine.

## End-to-End Architecture

```mermaid
flowchart LR
    subgraph Sources["Flow & Intent Sources"]
        PY["Python / Jupyter\n(notebook_flow.py)"]
        JSON["Static JSON\n(Bundle / String)"]
        PROMPT["User Natural-Language Goal"]
    end

    subgraph Intelligence["On-Device Intelligence & Agent Layer"]
        CML["Core ML\n(OnDeviceFlowDomainClassifier /\nNotebookFlowCoreMLRunner)"]
        TOOLS["Agent Tools\n(NotebookFlowAgentTool)"]
        FM["Apple FoundationModels\n(@Generable / LanguageModelSession)"]
        LLM["Custom LLM Provider\n(+ Self-Repair)"]
        AGENT["NotebookFlowAgent"]
    end

    PY -->|"export()"| JSON
    JSON -->|"NotebookFlowLoader"| MODEL["NotebookFlow\n(Validated Value Type)"]
    PROMPT --> AGENT
    AGENT --> CML
    AGENT --> TOOLS
    AGENT --> FM
    AGENT --> LLM
    AGENT --> MODEL

    MODEL --> STATE["FlowStateManager\n(@MainActor ObservableObject)"]
    STATE --> VIEW["NotebookFlowView /\nNotebookFlowAgentView"]
    VIEW --> RESULT["FlowResult\n(Codable Answers)"]
    RESULT -->|"inferOutcome()"| INSIGHT["FlowOutcomeInsight\n(Segment & Next Actions)"]
```

---

## Module Breakdown (`Sources/NotebookFlowKit/`)

| File | Responsibility |
| --- | --- |
| `NotebookFlow.swift` | Pure value types (`NotebookFlow`, `FlowScreen`, `FlowScreenType`, `FlowAnswer`, `FlowResult`), custom JSON alias decoding, and conditional route evaluation. |
| `NotebookFlowLoader.swift` | Stateless `Sendable` loader (`NotebookFlowLoader`), `Bundle` resource lookup (including folder subdirectories), and structural graph validation (`NotebookFlow.validate()`). |
| `FlowStateManager.swift` | `@MainActor` `ObservableObject` state machine driving step progression, history back-stack, `canAdvance` gating, dynamic flow reloading, and answer storage. |
| `NotebookFlowView.swift` | Adaptive iOS/macOS SwiftUI renderer with `initialAnswers` pre-population, `ViewThatFits` scrolling, keyboard `onSubmit`, and Xcode Canvas `#Preview` blocks. |
| `NotebookFlowTheme.swift` | Cross-platform (`UIKit` / `AppKit`) adaptive system color defaults and built-in presets (`.basic`, `.ocean`, `.forest`, `.warm`). |
| `NotebookFlowCoreML.swift` | Thread-safe `NotebookFlowCoreMLRunner` actor for `.mlmodelc`/`.mlpackage` inference, zero-setup `OnDeviceFlowDomainClassifier` (`MLMultiArray` + `NLEmbedding`), and `CoreMLRouteResolver`. |
| `NotebookFlowFoundationModels.swift` | Runtime availability inspection (`NotebookFlowFoundationModel`), `AppleFoundationModelProvider`, `@Generable` `AppleFoundationModelFlowSynthesizer`, and `AdaptiveFlowLLMProvider`. |
| `NotebookFlowAgent.swift` | 4-stage reasoning & inference engine (`NotebookFlowAgent`), `FlowAgentInference`, `FlowAgentPlan`, `FlowOutcomeInsight`, `NotebookFlowAgentTool` registry, and LLM validation self-repair. |
| `NotebookFlowAgentView.swift` | Drop-in SwiftUI agent experience walking users from natural-language intent to inference review, tailored flow execution, and post-completion insight summary. |
| `NotebookFlowAI.swift` | Provider-agnostic LLM prompt builder, Markdown JSON fence cleaner, and `NotebookFlowAIGenerator`. |
| `NotebookFlowKit.docc/` | Compiled Apple DocC catalog providing offline guides and API docs inside Xcode (`⌃⇧⌘D`). |

---

## Swift 6 Concurrency Design

- **Pure `Sendable` Value & Service Types**: `NotebookFlow`, `FlowScreen`, `FlowResult`, `NotebookFlowLoader`, `NotebookFlowAgent`, `FlowAgentInference`, `FlowAgentPlan`, `FlowOutcomeInsight`, `CoreMLFeatureInput`, `CoreMLFlowPrediction`, and `AdaptiveFlowLLMProvider` are strictly `Sendable` without `@unchecked` escapes.
- **Actor-Isolated Core ML (`NotebookFlowCoreMLRunner`)**: Objective-C `MLModel` and `NLModel` instances remain isolated inside `NotebookFlowCoreMLRunner`, exchanging only `Sendable` value types across concurrency domains.
- **`@MainActor` UI State (`FlowStateManager`)**: Guarantees race-free `@Published` mutations for SwiftUI views and deterministic unit tests.
