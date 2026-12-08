# Flow Agent & Intent Inference

Let users state what they want in natural language while `NotebookFlowKit` infers intent, synthesizes an adaptive flow, and deduces post-completion insights.

## Overview

``NotebookFlowAgent`` orchestrates **Core ML**, **Apple Foundation Models**, extensible **Agent Tools**, and deterministic on-device planning in a transparent 4-stage loop:

1. **Perceive & Classify**: Classifies domain probabilities (``FlowDomain``) via Core ML and extracts explicit user signals (name, experience level, daily duration, topics, optionality, and branching cues).
2. **Consult Tools**: Executes registered ``NotebookFlowAgentTool`` instances to gather app-specific or UX context.
3. **Infer & Synthesize**: Produces ``FlowAgentInference`` and a personalized ``NotebookFlow``—automatically preferring Apple's on-device `FoundationModels` when available, supporting custom ``NotebookFlowLLMProvider`` implementations with automatic validation self-repair, and falling back seamlessly to a built-in on-device planner on older OS versions or simulators.
4. **Deduce Outcome Insights**: Analyzes completed ``FlowResult`` answers via ``NotebookFlowAgent/inferOutcome(from:plan:)`` to return a ``FlowOutcomeInsight`` containing a predicted user segment and actionable next steps.

## Drop-In SwiftUI Experience

Present the complete prompt → inference summary → tailored flow → outcome insight journey with ``NotebookFlowAgentView``:

```swift
import SwiftUI
import NotebookFlowKit

struct PersonalizedSetupView: View {
    var body: some View {
        NotebookFlowAgentView { session in
            print("Domain:", session.plan.inference.domain.displayTitle)
            print("Segment:", session.outcome.predictedSegment)
            print("Actions:", session.outcome.recommendedActions)
        }
    }
}
```

## Programmatic Inference & Flow Planning

Use ``NotebookFlowAgent`` directly in view models, services, or unit tests:

```swift
let agent = NotebookFlowAgent()

// 1. Inspect structured deductions alone:
let inference = try await agent.infer(
    from: "I want a 15-minute daily SwiftUI and Core ML study plan for an intermediate learner named Deniz."
)
print(inference.domain)             // .learning
print(inference.extractedContext)   // ["duration": "15 min", "level": "Intermediate", "name": "Deniz", ...]

// 2. Or build a complete validated plan + auditable reasoning trace:
let plan = try await agent.planFlow(
    for: "Create a wellness check-in flow that branches gently if recovering from an injury."
)

// 3. Render with pre-filled answers and inferred theme:
NotebookFlowView(
    flow: plan.flow,
    initialAnswers: plan.inference.extractedAnswers,
    theme: plan.inference.recommendedTheme
) { result in
    Task {
        let outcome = await agent.inferOutcome(from: result, plan: plan)
        print(outcome.headline, outcome.recommendedActions)
    }
}
```

## Registering Custom Agent Tools

Conform to ``NotebookFlowAgentTool`` to give the agent access to live app state or user cohorts:

```swift
struct SubscriptionTierTool: NotebookFlowAgentTool {
    let name = "subscriptionTier"
    let description = "Supplies the signed-in user's current plan tier."

    func execute(query: String, domain: FlowDomain) async throws -> String {
        "Active tier: Pro Trial (unlocks advanced analytics screens)"
    }
}

let agent = NotebookFlowAgent(tools: [FlowCatalogAdvisorTool(), SubscriptionTierTool()])
```
