# Apple Foundation Models & Core ML Integration

NotebookFlowKit integrates first-party on-device intelligence from **Apple `FoundationModels`** and **Core ML** (`CoreML` + `NaturalLanguage`) with **zero external dependencies** and full backward compatibility down to **iOS 16+** and **macOS 13+**.

---

## 1. Apple `FoundationModels` (On-Device LLM)

On **iOS 26+** and **macOS 26+** devices with Apple Intelligence enabled, NotebookFlowKit runs language generation entirely on-device—private, offline-capable, and free of API key management or per-token billing.

### Checking Runtime Availability

Always check `NotebookFlowFoundationModel.currentAvailability` when building custom UI around Apple Intelligence:

```swift
import NotebookFlowKit

switch NotebookFlowFoundationModel.currentAvailability {
case .available:
    // Ready to generate on-device
    break
case .appleIntelligenceNotEnabled:
    // Guide user to enable Apple Intelligence in System Settings
    break
case .modelNotReady:
    // Model assets are still downloading/preparing
    break
case .deviceNotEligible, .unsupportedOS, .unavailable:
    // Automatically use fallback LLM or built-in Core ML agent planner
    break
}
```

### Guided Structured Generation (`@Generable` & `@Guide`)

`AppleFoundationModelFlowSynthesizer` uses Apple's `@Generable` and `@Guide` macros (`GenerableAgentPlanBlueprint`, `GenerableFlowScreenBlueprint`, `GenerableOutcomeBlueprint`) with constrained token sampling so the on-device model emits strongly-typed Swift structs rather than brittle freeform text:

```swift
if #available(iOS 26.0, macOS 26.0, *) {
    let synthesizer = AppleFoundationModelFlowSynthesizer()
    let blueprint = try await synthesizer.synthesizePlan(
        for: "Create a 4-step mindfulness onboarding flow.",
        domain: .wellness
    )
    let flow = blueprint.toNotebookFlow()
    try flow.validate()
}
```

### Using `AppleFoundationModelProvider` & `AdaptiveFlowLLMProvider`

You can also plug Apple's on-device model directly into `NotebookFlowAIGenerator`—or pair it with an automatic fallback for older devices and simulators:

```swift
// Direct on-device provider (iOS 26+ / macOS 26+):
if #available(iOS 26.0, macOS 26.0, *) {
    let generator = NotebookFlowAIGenerator.appleFoundationModels()
    let flow = try await generator.generateFlow(from: "Create a study habit check-in.")
}

// Adaptive provider (uses Apple FoundationModels when available, otherwise `fallback`):
let adaptiveGenerator = NotebookFlowAIGenerator.adaptive(fallback: myCloudProvider)
let flow = try await adaptiveGenerator.generateFlow(from: "Create a product feedback survey.")
```

---

## 2. Core ML Integration (`CoreML` & `NaturalLanguage`)

Core ML powers fast, deterministic on-device classification across **all** supported OS versions (**iOS 16+** and **macOS 13+**).

### Zero-Configuration Domain Classifier (`OnDeviceFlowDomainClassifier`)

`OnDeviceFlowDomainClassifier` works out of the box with no `.mlmodel` download required—combining `NaturalLanguage` word-embedding similarity with Core ML `MLMultiArray` softmax normalization across seven `FlowDomain` categories (`onboarding`, `survey`, `quiz`, `setupWizard`, `learning`, `wellness`, `productivity`):

```swift
let classifier = OnDeviceFlowDomainClassifier()
let prediction = try await classifier.predict(
    text: "Help me set up a daily meditation and breathing routine."
)

print(prediction.label)          // "wellness"
print(prediction.confidence)     // 0.0 ... 1.0
print(prediction.probabilities)  // Normalized probability distribution summing to 1.0
```

### Running Custom `.mlmodelc` / `.mlpackage` Models (`NotebookFlowCoreMLRunner`)

Have a custom **Create ML Text Classifier** or **Tabular Core ML Classifier** trained on your own product data? `NotebookFlowCoreMLRunner` is a Swift 6 `actor` that isolates `MLModel` and `NLModel` instances safely off the main thread:

```swift
// Load a compiled .mlmodelc or source .mlpackage from your app bundle:
let runner = try NotebookFlowCoreMLRunner(
    modelName: "SupportTopicClassifier",
    bundle: .main
)

// 1. Classify natural-language text (uses NLModel automatically for Create ML Text Classifiers):
let textPrediction = try await runner.predict(
    text: "My invoice was charged twice this month"
)

// 2. Run tabular / numeric / MLMultiArray feature inference:
let tabularPrediction = try await runner.predict(features: [
    "plan_tier": .string("pro"),
    "days_active": .int(14),
    "engagement_vector": .doubleArray([0.82, 0.45, 0.91])
])

// 3. Score a completed FlowResult directly:
let segmentPrediction = try await runner.predict(result: completedFlowResult)
```

### Dynamic Freeform Routing (`CoreMLRouteResolver`)

When a screen collects open-ended `.input` text instead of fixed radio buttons, `CoreMLRouteResolver` classifies the user's sentence via any `NotebookFlowCoreMLPredictor` and maps the predicted label to `FlowScreen.routes`:

```swift
let supportScreen = FlowScreen(
    id: "issue_description",
    type: .input,
    title: "Describe how we can help today",
    next: "general_help",
    routes: [
        "billing": "billing_specialist",
        "technical": "diagnostics_wizard"
    ]
)

let resolver = CoreMLRouteResolver(predictor: runner, minimumConfidence: 0.45)
let nextScreenID = await resolver.resolveNextScreenID(
    for: supportScreen,
    answer: .text("I need a refund on my annual renewal")
)
// -> "billing_specialist"
```
