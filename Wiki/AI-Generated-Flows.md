# AI Generated Flows, Foundation Models & Core ML

NotebookFlowKit supports three complementary intelligence layers with zero third-party SDK dependencies:

1. **Flow Agent & Inference (`NotebookFlowAgent` & `NotebookFlowAgentView`)**: Infers user intent, classifies domains via Core ML, consults tools, synthesizes flows, and deduces post-completion insights (`FlowOutcomeInsight`).
2. **Apple `FoundationModels` (iOS 26+ / macOS 26+)**: Private, zero-cost on-device generation using `SystemLanguageModel.default`, `LanguageModelSession`, and `@Generable` constrained decoding (`AppleFoundationModelProvider`, `AppleFoundationModelFlowSynthesizer`, and `AdaptiveFlowLLMProvider`).
3. **Provider-Agnostic Custom LLMs (`NotebookFlowLLMProvider`)**: Connect OpenAI, Anthropic, Gemini, or local Ollama endpoints with automatic JSON fence cleaning and validation.

> See [`Docs/Flow-Agent-and-Inference.md`](../Docs/Flow-Agent-and-Inference.md), [`Docs/Foundation-Models-and-CoreML.md`](../Docs/Foundation-Models-and-CoreML.md), and [`Docs/AI-Generated-Flows.md`](../Docs/AI-Generated-Flows.md) for complete examples.

## Quick Example: Flow Agent

```swift
import NotebookFlowKit

let agent = NotebookFlowAgent()
let plan = try await agent.planFlow(
    for: "I want a 15-minute daily SwiftUI and Core ML study plan for an intermediate developer."
)

NotebookFlowView(
    flow: plan.flow,
    initialAnswers: plan.inference.extractedAnswers,
    theme: plan.inference.recommendedTheme
) { result in
    Task {
        let outcome = await agent.inferOutcome(from: result, plan: plan)
        print(outcome.predictedSegment, outcome.recommendedActions)
    }
}
```

## Quick Example: Apple Foundation Models with Fallback

```swift
let generator = NotebookFlowAIGenerator.adaptive(fallback: myFallbackProvider)
let flow = try await generator.generateFlow(
    from: "Create a short onboarding flow for a personal productivity app."
)
```
