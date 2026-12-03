# Apple Foundation Models & Core ML

Run private, zero-latency on-device language generation and Core ML classification inside `NotebookFlowKit`.

## Overview

`NotebookFlowKit` integrates natively with Apple's on-device machine learning stack while keeping the package compatible with **iOS 16+** and **macOS 13+** and free of third-party SDK dependencies:

- **Apple `FoundationModels` (iOS 26+ / macOS 26+)**: Uses `SystemLanguageModel.default`, `LanguageModelSession`, and `@Generable` / `@Guide` constrained decoding for zero-cost, private on-device LLM generation.
- **Apple `CoreML` & `NaturalLanguage` (iOS 16+ / macOS 13+)**: Executes custom `.mlmodelc` / `.mlpackage` text and tabular classifiers inside a Swift 6 `Sendable` actor (``NotebookFlowCoreMLRunner``) alongside a built-in `MLMultiArray` + `NLEmbedding` domain classifier (``OnDeviceFlowDomainClassifier``) and freeform route resolver (``CoreMLRouteResolver``).

## Checking Apple Foundation Models Availability

Inspect ``NotebookFlowFoundationModel/currentAvailability`` at runtime to branch cleanly across hardware and Settings states:

```swift
switch NotebookFlowFoundationModel.currentAvailability {
case .available:
    print("On-device Apple Intelligence is ready!")
case .appleIntelligenceNotEnabled:
    print("Prompt user to enable Apple Intelligence in Settings.")
case .modelNotReady:
    print("Model weights are still preparing.")
case .deviceNotEligible, .unsupportedOS, .unavailable:
    print("Using fallback LLM or on-device Core ML planner.")
}
```

## Generating Flows with Apple Foundation Models

On iOS 26+ and macOS 26+, use ``NotebookFlowAIGenerator/appleFoundationModels(promptBuilder:)`` or ``AppleFoundationModelFlowSynthesizer``:

```swift
if #available(iOS 26.0, macOS 26.0, *) {
    let generator = NotebookFlowAIGenerator.appleFoundationModels()
    let flow = try await generator.generateFlow(
        from: "Create a 4-step focus timer setup wizard."
    )
}
```

To support older OS versions or simulators automatically, use ``NotebookFlowAIGenerator/adaptive(fallback:promptBuilder:)``:

```swift
let generator = NotebookFlowAIGenerator.adaptive(fallback: myCloudOrMockProvider)
let flow = try await generator.generateFlow(from: "Create a developer survey.")
```

## Classifying Intents & Answers with Core ML

### Built-In Zero-Setup Domain Classifier

``OnDeviceFlowDomainClassifier`` combines `NaturalLanguage` word embeddings with Core ML `MLMultiArray` softmax normalization—ready immediately without adding a `.mlmodel` file:

```swift
let classifier = OnDeviceFlowDomainClassifier()
let prediction = try await classifier.predict(
    text: "Help me practice daily breathing and sleep habits."
)
print(prediction.label)       // "wellness"
print(prediction.confidence)  // e.g. 0.89
```

### Custom `.mlmodelc` / `.mlpackage` Models

Load any Create ML Text Classifier or tabular Core ML model from your app bundle with ``NotebookFlowCoreMLRunner``:

```swift
let runner = try NotebookFlowCoreMLRunner(modelName: "CustomerChurnClassifier", bundle: .main)

// Classify raw text:
let intent = try await runner.predict(text: "Billing charged me twice")

// Or score a completed FlowResult directly:
let segment = try await runner.predict(result: completedFlowResult)
```

### Routing Freeform Text Answers via Core ML

Use ``CoreMLRouteResolver`` to map open-ended `.input` responses to conditional ``FlowScreen/routes`` targets:

```swift
let resolver = CoreMLRouteResolver(predictor: runner, minimumConfidence: 0.4)
let nextID = await resolver.resolveNextScreenID(for: currentScreen, answer: userAnswer)
```
