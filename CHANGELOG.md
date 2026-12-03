# Changelog

All notable changes to **NotebookFlowKit** are documented in this file.

## [Unreleased]

### Added
- **Flow Agent & Intent Inference Engine (`NotebookFlowAgent` & `NotebookFlowAgentView`)**:
  - 4-stage reasoning pipeline (perception & signal extraction → Core ML domain classification → `NotebookFlowAgentTool` consultation → flow synthesis & structural validation with automatic LLM self-repair).
  - Structured `FlowAgentInference`, `FlowAgentPlan`, auditable `FlowAgentStep` traces, and post-completion `FlowOutcomeInsight` deduction (`inferOutcome(from:plan:)`).
  - Drop-in `NotebookFlowAgentView` SwiftUI experience and dedicated **Flow Agent** tab in `NotebookFlowDemo`.
- **Native Apple `FoundationModels` Integration (`NotebookFlowFoundationModels.swift`)**:
  - Runtime availability inspection via `NotebookFlowFoundationModel.currentAvailability` (`FoundationModelAvailability`).
  - `AppleFoundationModelProvider` (`LanguageModelSession`), `@Generable` / `@Guide` constrained decoding (`AppleFoundationModelFlowSynthesizer`), and `AdaptiveFlowLLMProvider` automatic fallback.
- **Native Core ML Integration (`NotebookFlowCoreML.swift`)**:
  - Swift 6 `Sendable` `NotebookFlowCoreMLRunner` actor supporting custom `.mlmodelc`, `.mlpackage`, and Create ML `NLModel` classifiers, `MLMultiArray` numeric vectors, and direct `FlowResult` scoring.
  - Zero-setup `OnDeviceFlowDomainClassifier` (`MLMultiArray` softmax + `NLEmbedding` semantic distance) and `CoreMLRouteResolver` for routing open-ended `.input` answers.
- **Interactive Multiplatform Xcode Demo App** (`Demo/NotebookFlowDemo.xcodeproj`) for iOS 16+ and macOS 13+ with zero code-signing setup required.
- **Native Apple DocC Catalog** (`Sources/NotebookFlowKit/NotebookFlowKit.docc`) and full `///` Quick Help documentation across every public Swift symbol.
- **Comprehensive `Docs/` Documentation Suite**, **JSON Schema** (`Schema/notebook-flow.schema.json`), and **Jupyter Quickstart Notebook** (`Examples/notebook_flow_quickstart.ipynb`).
- **Core Swift & Python Enhancements**:
  - `initialAnswers` pre-population in `NotebookFlowView`, adaptive `ViewThatFits` scrolling, keyboard `onSubmit`, and `#Preview` Canvas blocks.
  - Built-in `NotebookFlowTheme` presets (`.ocean`, `.forest`, `.warm`), `Codable` `FlowResult`, `FlowStateManager.reset()`, and `NotebookFlowLoader.decode(jsonString:)`.
  - Python helper type annotations, `validate()`, `to_json()`, Jupyter `_repr_markdown_()` tables, and unit tests.
- **GitHub Actions CI** (`.github/workflows/ci.yml`) verifying strict Swift 6 concurrency, `swift test`, DocC compilation, macOS & iOS Simulator Demo builds, and Python tests.

### Fixed
- Resolved Swift 6 strict-concurrency `Sendable` conformance across `NotebookFlowLoader`, `NotebookFlowLLMProvider`, `NotebookFlowAIGenerator`, and Core ML model execution.
