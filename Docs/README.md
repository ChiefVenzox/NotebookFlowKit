# NotebookFlowKit Documentation

Welcome to the complete documentation hub for **NotebookFlowKit**. Every guide below works directly on GitHub, inside Markdown viewers, and alongside the native Apple **DocC** catalog built into Xcode (**Product > Build Documentation** or `⌃⇧⌘D`).

## Quick Navigation

| Guide | What You Will Learn |
| --- | --- |
| [Getting Started & Xcode Guide](Getting-Started-Xcode.md) | Run the bundled iOS/macOS Demo app (`⌘R`), preview flows in Xcode Canvas, build DocC docs (`⌃⇧⌘D`), and install via Swift Package Manager. |
| [JSON Flow Format & Schema](JSON-Flow-Format.md) | Complete JSON specification, screen fields, accepted type aliases, validation rules, and IDE autocomplete with `notebook-flow.schema.json`. |
| [SwiftUI Usage & Recipes](SwiftUI-Usage.md) | Render flows in sheets, `fullScreenCover`, or `NavigationStack`, persist onboarding state with `@AppStorage`, use `Bundle.module`, and drive `FlowStateManager`. |
| [Conditional Navigation](Conditional-Navigation.md) | Author linear steps and answer-based branching for `choice`, `multiChoice`, and `input` screens. |
| [Theming & Styling](Theming.md) | Use built-in presets (`.basic`, `.ocean`, `.forest`, `.warm`) or build custom adaptive Light/Dark themes with `NotebookFlowTheme`. |
| [AI-Generated Flows](AI-Generated-Flows.md) | Connect OpenAI, Anthropic, Gemini, Ollama, or on-device models via `NotebookFlowLLMProvider` and `NotebookFlowAIGenerator`. |
| [Python & Jupyter Helper](Python-Jupyter-Helper.md) | Build, preview, validate, and export flows from Python scripts or Jupyter notebooks using `Python/notebook_flow.py`. |
| [Complete API Reference](API-Reference.md) | Every public Swift and Python type, initializer, property, method, and error enum in one searchable page. |
| [Architecture Overview](Architecture.md) | Data flow diagrams, Swift 6 concurrency design (`Sendable` & `@MainActor`), and module structure. |
| [Testing Guide](Testing.md) | Run Swift and Python test suites and write fast, UI-free navigation tests with `FlowStateManager`. |
| [Troubleshooting & FAQ](Troubleshooting-and-FAQ.md) | Instant solutions for missing JSON files in Xcode bundles, disabled Continue buttons, SPM setup, and validation errors. |

## Accessing Documentation Inside Xcode

1. **Quick Help (`⌥`-Click)**: Every public type, initializer, property, and method in `Sources/NotebookFlowKit/` includes full DocC docstrings—Option-click any symbol in Xcode to view inline summaries and code snippets.
2. **Developer Documentation Window (`⌃⇧⌘D`)**: Open either `Package.swift` or `Demo/NotebookFlowDemo.xcodeproj` in Xcode and select **Product > Build Documentation** to browse the compiled `NotebookFlowKit.docc` catalog offline.
