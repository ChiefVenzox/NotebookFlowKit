# Roadmap

NotebookFlowKit keeps its core small, dependency-free, and ergonomic in Xcode.

## Completed Foundations

- Formal JSON Schema (`Schema/notebook-flow.schema.json`)
- Multiplatform iOS & macOS Demo Xcode App (`Demo/NotebookFlowDemo.xcodeproj`)
- Apple DocC Documentation Catalog (`NotebookFlowKit.docc`) & SwiftUI `#Preview` macros
- Built-in theme presets (`.basic`, `.ocean`, `.forest`, `.warm`)
- `Codable` `FlowResult` for straightforward persistence

## Future Ideas

### Additional Screen Types

- `numberInput`
- `dateInput`
- `rating`
- `slider`
- `toggle`
- `markdown`
- `review`

### Richer Result Metadata

- completion timestamp
- elapsed duration

### Built-In Persistence Key

Allow flows to auto-save and resume mid-journey across app launches:

```swift
NotebookFlowView(
    fileName: "starter_flow",
    persistenceKey: "onboarding_v1",
    onComplete: { result in
        print(result.answers)
    }
)
```

### Custom Screen Render Hooks

Allow apps to supply custom SwiftUI views for specific screen IDs while keeping `FlowStateManager` routing and answer collection.

## Guiding Principles

- Keep JSON easy to author from Python and Jupyter.
- Keep the Swift API small, `Sendable`-safe, and clear.
- Avoid external dependencies.
- Prefer native SwiftUI controls.
- Keep navigation logic testable outside views.
