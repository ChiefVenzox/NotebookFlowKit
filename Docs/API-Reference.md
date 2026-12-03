# Complete API Reference

Single-page reference for every public type, initializer, property, and method in `NotebookFlowKit`.

> **Tip**: All symbols below also include inline Xcode Quick Help (`⌥`-click) and compiled DocC pages (`⌃⇧⌘D` in Xcode).

---

## Views & Styling

### `NotebookFlowView`

```swift
public struct NotebookFlowView: View {
    public init(
        fileName: String,
        bundle: Bundle = .main,
        initialAnswers: [String: FlowAnswer] = [:],
        theme: NotebookFlowTheme = .basic,
        showsProgress: Bool = true,
        onComplete: @escaping (FlowResult) -> Void
    )

    public init(
        flow: NotebookFlow,
        initialAnswers: [String: FlowAnswer] = [:],
        theme: NotebookFlowTheme = .basic,
        showsProgress: Bool = true,
        onComplete: @escaping (FlowResult) -> Void
    )
}
```

### `NotebookFlowAgentView`

```swift
public struct NotebookFlowAgentView: View {
    public static let defaultSuggestions: [String]

    public init(
        agent: NotebookFlowAgent = NotebookFlowAgent(),
        initialPrompt: String = "",
        suggestions: [String] = NotebookFlowAgentView.defaultSuggestions,
        onComplete: @escaping (FlowAgentSessionResult) -> Void = { _ in }
    )
}
```

### `NotebookFlowTheme`

```swift
public struct NotebookFlowTheme: Equatable, Sendable {
    public static let basic: NotebookFlowTheme
    public static let ocean: NotebookFlowTheme
    public static let forest: NotebookFlowTheme
    public static let warm: NotebookFlowTheme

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
}
```

---

## Flow Agent & Inference Engine

### `NotebookFlowAgent`

```swift
public struct NotebookFlowAgent: Sendable {
    public init(
        llmProvider: (any NotebookFlowLLMProvider)? = nil,
        coreMLPredictor: any NotebookFlowCoreMLPredictor = OnDeviceFlowDomainClassifier(),
        tools: [any NotebookFlowAgentTool] = [FlowCatalogAdvisorTool()],
        preferAppleFoundationModels: Bool = true,
        maxRepairAttempts: Int = 1
    )

    public func infer(from userRequest: String) async throws -> FlowAgentInference
    public func planFlow(for userRequest: String) async throws -> FlowAgentPlan
    public func inferOutcome(from result: FlowResult, plan: FlowAgentPlan? = nil) async -> FlowOutcomeInsight
}
```

### `FlowAgentInference`, `FlowAgentPlan`, `FlowOutcomeInsight` & `FlowAgentSessionResult`

```swift
public struct FlowAgentInference: Codable, Equatable, Sendable {
    public let userRequest: String
    public let inferredIntent: String
    public let domain: FlowDomain
    public let domainConfidence: Double
    public let domainProbabilities: [String: Double]
    public let suggestedTone: String
    public let requiresBranching: Bool
    public let estimatedScreenCount: Int
    public let recommendedThemeName: String
    public let extractedContext: [String: String]
    public let extractedAnswers: [String: FlowAnswer]
    public let keyAssumptions: [String]
    public let activeBackend: String
    public var recommendedTheme: NotebookFlowTheme { get }
}

public struct FlowAgentPlan: Codable, Equatable, Sendable {
    public let inference: FlowAgentInference
    public let flow: NotebookFlow
    public let reasoningTrace: [FlowAgentStep]
}

public struct FlowOutcomeInsight: Codable, Equatable, Sendable {
    public let headline: String
    public let predictedSegment: String
    public let summary: String
    public let confidence: Double
    public let recommendedActions: [String]
}

public struct FlowAgentSessionResult: Codable, Equatable, Sendable {
    public let plan: FlowAgentPlan
    public let flowResult: FlowResult
    public let outcome: FlowOutcomeInsight
}
```

### `NotebookFlowAgentTool` & `FlowAgentStep`

```swift
public protocol NotebookFlowAgentTool: Sendable {
    var name: String { get }
    var description: String { get }
    func shouldInvoke(for request: String, domain: FlowDomain) -> Bool
    func execute(query: String, domain: FlowDomain) async throws -> String
}

public struct FlowCatalogAdvisorTool: NotebookFlowAgentTool {
    public init()
}

public struct FlowAgentStep: Codable, Equatable, Identifiable, Sendable {
    public let id: String
    public let kind: FlowAgentStepKind
    public let title: String
    public let detail: String
}
```

---

## Apple Foundation Models Integration

### `NotebookFlowFoundationModel` & `FoundationModelAvailability`

```swift
public enum FoundationModelAvailability: Equatable, Sendable {
    case available
    case deviceNotEligible
    case appleIntelligenceNotEnabled
    case modelNotReady
    case unsupportedOS
    case unavailable(String)

    public var isAvailable: Bool { get }
    public var statusDescription: String { get }
}

public enum NotebookFlowFoundationModel {
    public static var currentAvailability: FoundationModelAvailability { get }
}
```

### `AppleFoundationModelProvider`, `AppleFoundationModelFlowSynthesizer` & `AdaptiveFlowLLMProvider`

```swift
@available(iOS 26.0, macOS 26.0, *)
public struct AppleFoundationModelProvider: NotebookFlowLLMProvider, Sendable {
    public init(systemInstructions: String = "...")
    public func generate(prompt: String) async throws -> String
}

@available(iOS 26.0, macOS 26.0, *)
public struct AppleFoundationModelFlowSynthesizer: Sendable {
    public init()
    public func synthesizePlan(for userRequest: String, domain: FlowDomain, toolContext: String = "") async throws -> GenerableAgentPlanBlueprint
    public func synthesizeOutcome(from result: FlowResult, originalIntent: String) async throws -> GenerableOutcomeBlueprint
}

public struct AdaptiveFlowLLMProvider: NotebookFlowLLMProvider, Sendable {
    public init(fallback fallbackProvider: any NotebookFlowLLMProvider)
    public func generate(prompt: String) async throws -> String
}
```

---

## Core ML Integration

### `FlowDomain`, `CoreMLFeatureInput` & `CoreMLFlowPrediction`

```swift
public enum FlowDomain: String, Codable, Equatable, CaseIterable, Sendable {
    case onboarding, survey, quiz, setupWizard, learning, wellness, productivity
    public var displayTitle: String { get }
    public var suggestedTheme: NotebookFlowTheme { get }
}

public enum CoreMLFeatureInput: Codable, Equatable, Sendable {
    case string(String)
    case int(Int64)
    case double(Double)
    case bool(Bool)
    case doubleArray([Double])
}

public struct CoreMLFlowPrediction: Codable, Equatable, Sendable {
    public let label: String
    public let probabilities: [String: Double]
    public let confidence: Double
    public let engineName: String
}
```

### `NotebookFlowCoreMLPredictor`, `NotebookFlowCoreMLRunner`, `OnDeviceFlowDomainClassifier` & `CoreMLRouteResolver`

```swift
public protocol NotebookFlowCoreMLPredictor: Sendable {
    func predict(text: String) async throws -> CoreMLFlowPrediction
    func predict(features: [String: CoreMLFeatureInput]) async throws -> CoreMLFlowPrediction
    func predict(result: FlowResult) async throws -> CoreMLFlowPrediction
}

public actor NotebookFlowCoreMLRunner: NotebookFlowCoreMLPredictor {
    public init(modelURL: URL, textInputFeatureName: String = "text", labelOutputFeatureName: String? = nil, probabilitiesOutputFeatureName: String? = nil)
    public init(modelName: String, bundle: Bundle = .main, textInputFeatureName: String = "text", labelOutputFeatureName: String? = nil, probabilitiesOutputFeatureName: String? = nil) throws
}

public struct OnDeviceFlowDomainClassifier: NotebookFlowCoreMLPredictor, Sendable {
    public init()
    public func classifyDomain(for text: String) async -> (domain: FlowDomain, prediction: CoreMLFlowPrediction)
}

public struct CoreMLRouteResolver: Sendable {
    public init(predictor: any NotebookFlowCoreMLPredictor = OnDeviceFlowDomainClassifier(), minimumConfidence: Double = 0.35)
    public func resolveNextScreenID(for screen: FlowScreen, answer: FlowAnswer?) async -> String?
}
```

---

## Core Flow Models, Loading & State

- **`NotebookFlow`**: `init(name:screens:)`, `validate()`
- **`FlowScreen`**: `init(id:type:title:subtitle:options:placeholder:next:routes:required:)`, `nextScreenID(for:)`
- **`FlowScreenType`**: `.text`, `.choice`, `.multiChoice`, `.input`, `.completion`
- **`FlowAnswer`**: `.text(String)`, `.choice(String)`, `.choices([String])`
- **`FlowResult`**: `flowName`, `answers`, `text(_:)`, `choice(_:)`, `choices(_:)` (`Codable`)
- **`NotebookFlowLoader`**: `load(named:bundle:)`, `load(from:)`, `decode(jsonString:)`, `decode(_:)`
- **`FlowStateManager`**: `currentScreen`, `answers`, `isCompleted`, `canGoBack`, `canAdvance`, `progressFraction`, `visitedScreenIDs`, `setText(_:for:)`, `selectChoice(_:for:)`, `toggleChoice(_:for:)`, `reset(answers:)`, `load(_:answers:)`, `goBack()`, `advance()`, `completionResult()`
- **`NotebookFlowAIGenerator`**: `init(provider:promptBuilder:)`, `.appleFoundationModels(promptBuilder:)`, `.adaptive(fallback:promptBuilder:)`, `generateFlow(from:)`
