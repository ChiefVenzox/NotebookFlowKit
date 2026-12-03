# Changelog

All notable changes to **NotebookFlowKit** are documented in this file.

## [Unreleased]

### Added
- **Interactive Multiplatform Xcode Demo App** (`Demo/NotebookFlowDemo.xcodeproj`) for iOS 16+ and macOS 13+ featuring Flow Gallery, Live JSON Lab, and AI Flow Studio with zero code-signing setup required.
- **Native Apple DocC Catalog** (`Sources/NotebookFlowKit/NotebookFlowKit.docc`) and full `///` Quick Help documentation across every public Swift symbol.
- **Xcode Canvas `#Preview` Macros** in `NotebookFlowView.swift` for instant visual previews when opening `Package.swift`.
- **Comprehensive `Docs/` Documentation Suite**: Getting Started & Xcode Guide, API Reference, Architecture Overview, JSON Flow Format, SwiftUI Usage, Conditional Navigation, Theming, AI-Generated Flows, Python/Jupyter Helper, Testing, and Troubleshooting & FAQ.
- **Formal JSON Schema** (`Schema/notebook-flow.schema.json`, Draft 2020-12) for IDE autocomplete and validation.
- **Jupyter Quickstart Notebook** (`Examples/notebook_flow_quickstart.ipynb`) and `Examples/multi_choice_survey.json`.
- **Swift API Enhancements**:
  - Built-in `NotebookFlowTheme` presets: `.ocean`, `.forest`, and `.warm` alongside `.basic`, plus `Equatable` conformance.
  - `NotebookFlowLoader.decode(jsonString:)` and bundle subdirectory resource lookup.
  - `FlowStateManager.reset(answers:)`, `FlowStateManager.load(_:answers:)`, and `FlowStateManager.visitedScreenIDs`.
  - `Codable` conformance on `FlowResult` and `CaseIterable` conformance on `FlowScreenType`.
  - Adaptive `ViewThatFits` vertical scrolling and keyboard `onSubmit` support in `NotebookFlowView`, plus automatic reload when an in-memory `NotebookFlow` value changes.
- **Python Helper Enhancements**: Type annotations, `validate()`, `to_json()`, Jupyter `_repr_markdown_()` table rendering, and unit tests (`Python/test_notebook_flow.py`).
- **GitHub Actions CI** (`.github/workflows/ci.yml`) verifying `swift test`, strict Swift concurrency, DocC builds, Demo Xcode builds (macOS & iOS Simulator), and Python tests.

### Fixed
- Resolved Swift 6 strict-concurrency `Sendable` conformance on `NotebookFlowLoader`, `NotebookFlowLLMProvider`, and `NotebookFlowAIGenerator` by eliminating non-`Sendable` stored `JSONDecoder` instances.
