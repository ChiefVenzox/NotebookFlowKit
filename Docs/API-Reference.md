# Complete API Reference

Single-page reference for every public type, initializer, property, and method in `NotebookFlowKit`.

> **Tip**: All symbols below also include inline Xcode Quick Help (`⌥`-click) and compiled DocC pages (`⌃⇧⌘D` in Xcode).

---

## Views & Styling

### `NotebookFlowView`

```swift
public struct NotebookFlowView: View
```

Native SwiftUI view that renders a `NotebookFlow`, manages back-stack history and step progress, and invokes `onComplete` with a `FlowResult`.

#### Initializers

```swift
// Load a JSON resource from a Bundle (.main by default):
public init(
    fileName: String,
    bundle: Bundle = .main,
    theme: NotebookFlowTheme = .basic,
    showsProgress: Bool = true,
    onComplete: @escaping (FlowResult) -> Void
)

// Render an in-memory NotebookFlow (automatically reloads if `flow` changes):
public init(
    flow: NotebookFlow,
    theme: NotebookFlowTheme = .basic,
    showsProgress: Bool = true,
    onComplete: @escaping (FlowResult) -> Void
)
```

---

### `NotebookFlowTheme`

```swift
public struct NotebookFlowTheme: Equatable, Sendable
```

Visual customization model for `NotebookFlowView`.

#### Presets

- `NotebookFlowTheme.basic` — Adaptive system colors (default)
- `NotebookFlowTheme.ocean` — Ocean-blue accent (`12pt` corner radius)
- `NotebookFlowTheme.forest` — Forest-green accent (`12pt` corner radius)
- `NotebookFlowTheme.warm` — Warm terracotta accent (`14pt` corner radius)

#### Initializer & Properties

```swift
public init(
    backgroundColor: Color? = nil,
    foregroundColor: Color = Color.primary,
    secondaryForegroundColor: Color = Color.secondary,
    accentColor: Color = Color(red: 0, green: 0.48, blue: 1),
    optionBackgroundColor: Color? = nil,
    optionBorderColor: Color = Color.gray.opacity(0.2),
    selectedOptionBackgroundColor: Color = Color(red: 0, green: 0.48, blue: 1).opacity(0.12),
    selectedOptionForegroundColor: Color = Color.primary,
    cornerRadius: CGFloat = 8,
    spacing: CGFloat = 16
)
```

---

## Flow Models & Results

### `NotebookFlow`

```swift
public struct NotebookFlow: Codable, Equatable, Sendable {
    public let name: String
    public let screens: [FlowScreen]

    public init(name: String, screens: [FlowScreen])
    public func validate() throws
}
```

---

### `FlowScreen`

```swift
public struct FlowScreen: Codable, Equatable, Identifiable, Sendable {
    public let id: String
    public let type: FlowScreenType
    public let title: String
    public let subtitle: String?
    public let options: [String]
    public let placeholder: String?
    public let next: String?
    public let routes: [String: String]
    public let required: Bool

    public init(
        id: String,
        type: FlowScreenType,
        title: String,
        subtitle: String? = nil,
        options: [String] = [],
        placeholder: String? = nil,
        next: String? = nil,
        routes: [String: String] = [:],
        required: Bool? = nil
    )

    public func nextScreenID(for answer: FlowAnswer?) -> String?
}
```

---

### `FlowScreenType`

```swift
public enum FlowScreenType: String, Codable, Equatable, CaseIterable, Sendable {
    case text
    case choice
    case multiChoice
    case input
    case completion
}
```

---

### `FlowAnswer`

```swift
public enum FlowAnswer: Codable, Equatable, Sendable, CustomStringConvertible {
    case text(String)
    case choice(String)
    case choices([String])

    public var description: String { get }
    public var stringValue: String? { get }
    public var arrayValue: [String]? { get }
}
```

---

### `FlowResult`

```swift
public struct FlowResult: Codable, Equatable, Sendable {
    public let flowName: String
    public let answers: [String: FlowAnswer]

    public init(flowName: String, answers: [String: FlowAnswer])

    public func text(_ screenID: String) -> String?
    public func choice(_ screenID: String) -> String?
    public func choices(_ screenID: String) -> [String]
}
```

---

## Loading & Validation

### `NotebookFlowLoader`

```swift
public struct NotebookFlowLoader: Sendable {
    public init()

    public func load(named fileName: String, bundle: Bundle = .main) throws -> NotebookFlow
    public func load(from url: URL) throws -> NotebookFlow
    public func decode(jsonString: String) throws -> NotebookFlow
    public func decode(_ data: Data) throws -> NotebookFlow
}
```

---

### `NotebookFlowError`

```swift
public enum NotebookFlowError: Error, Equatable, LocalizedError, Sendable {
    case emptyFlow
    case duplicateScreenID(String)
    case missingNextScreen(from: String, next: String)
    case missingOptions(screenID: String)
    case fileNotFound(String)
}
```

---

## Navigation & State Management

### `FlowStateManager`

```swift
@MainActor
public final class FlowStateManager: ObservableObject {
    public private(set) var flow: NotebookFlow
    @Published public private(set) var currentScreen: FlowScreen?
    @Published public private(set) var answers: [String: FlowAnswer]
    @Published public private(set) var isCompleted: Bool

    public init(flow: NotebookFlow, answers: [String: FlowAnswer] = [:])

    public var canGoBack: Bool { get }
    public var canAdvance: Bool { get }
    public var currentStepIndex: Int { get }
    public var totalScreens: Int { get }
    public var progressFraction: Double { get }
    public var visitedScreenIDs: [String] { get }

    public func setText(_ value: String, for screenID: String)
    public func selectChoice(_ option: String, for screenID: String)
    public func toggleChoice(_ option: String, for screenID: String)
    public func answer(for screenID: String) -> FlowAnswer?

    public func reset(answers: [String: FlowAnswer] = [:])
    public func load(_ newFlow: NotebookFlow, answers: [String: FlowAnswer] = [:])

    @discardableResult public func goBack() -> FlowScreen?
    @discardableResult public func advance() -> FlowNavigationEvent
    public func completionResult() -> FlowResult
}
```

### `FlowNavigationEvent`

```swift
public enum FlowNavigationEvent: Equatable, Sendable {
    case advanced(to: FlowScreen)
    case completed(FlowResult)
    case blocked
    case failed(NotebookFlowError)
}
```

---

## AI Flow Generation

### `NotebookFlowLLMProvider`

```swift
public protocol NotebookFlowLLMProvider: Sendable {
    func generate(prompt: String) async throws -> String
}
```

### `NotebookFlowPromptBuilder`

```swift
public struct NotebookFlowPromptBuilder: Sendable {
    public init()
    public var schemaInstruction: String { get }
    public func buildPrompt(from userPrompt: String) -> String
}
```

### `NotebookFlowAIGenerator`

```swift
public struct NotebookFlowAIGenerator: Sendable {
    public init(
        provider: any NotebookFlowLLMProvider,
        promptBuilder: NotebookFlowPromptBuilder = NotebookFlowPromptBuilder()
    )

    public func generateFlow(from userPrompt: String) async throws -> NotebookFlow
}
```

### `NotebookFlowAIError`

```swift
public enum NotebookFlowAIError: Error, Equatable, LocalizedError, Sendable {
    case invalidJSON
    case validationFailed
    case providerFailed
    case emptyResponse
}
```
