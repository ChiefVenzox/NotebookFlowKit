# Flow Agent & Intent Inference

`NotebookFlowAgent` and `NotebookFlowAgentView` turn natural-language user statements into **structured inferences**, **tailored multi-step SwiftUI flows**, and **post-completion personalization insights**.

---

## How the Agent Loop Works

```mermaid
flowchart TD
    REQ["User Request\n('I want a 15-min daily SwiftUI & Core ML study plan...')"]
    PER["1. Perception & Entity Extraction\n(name, duration, level, topics, branching cues)"]
    CML["2. Core ML Classification\n(FlowDomain probabilities & confidence)"]
    TOOLS["3. Agent Tool Consultation\n(NotebookFlowAgentTool registry)"]
    SYN["4. Flow Synthesis & Validation\n(Apple FoundationModels @Generable -> Custom LLM + Self-Repair -> On-Device Planner)"]
    VIEW["5. Interactive SwiftUI Execution\n(NotebookFlowView + pre-filled answers + inferred theme)"]
    OUT["6. Post-Completion Outcome Inference\n(FlowOutcomeInsight: segment, summary, next actions)"]

    REQ --> PER --> CML --> TOOLS --> SYN --> VIEW --> OUT
```

---

## 1. Drop-In SwiftUI Agent View (`NotebookFlowAgentView`)

Add a complete natural-language agent experience in three lines of Swift:

```swift
import SwiftUI
import NotebookFlowKit

struct AgentSetupScreen: View {
    var body: some View {
        NotebookFlowAgentView { sessionResult in
            print("Inferred intent:", sessionResult.plan.inference.inferredIntent)
            print("Classified domain:", sessionResult.plan.inference.domain.displayTitle)
            print("Predicted user segment:", sessionResult.outcome.predictedSegment)
            print("Recommended actions:", sessionResult.outcome.recommendedActions)
        }
    }
}
```

`NotebookFlowAgentView` walks the user through four smooth stages:

1. **Prompt Screen**: Natural-language input field with customizable suggestion chips and a live runtime engine badge.
2. **Inference Review Card**: Shows the Core ML domain + confidence %, extracted signals (such as name, experience level, or duration), key assumptions, and an expandable step-by-step **Reasoning Trace**.
3. **Personalized Flow**: Renders the generated `NotebookFlow` using the agent's `recommendedTheme` and pre-populated `extractedAnswers`.
4. **Outcome Summary**: Deduces a `FlowOutcomeInsight` from the user's completed `FlowResult`.

---

## 2. Programmatic Inference (`agent.infer` & `agent.planFlow`)

Use `NotebookFlowAgent` directly inside your own view models, onboarding coordinators, or backend/CLI workflows:

```swift
import NotebookFlowKit

let agent = NotebookFlowAgent()

// Deduce structured intent & extracted context without rendering UI:
let inference = try await agent.infer(
    from: "I want a 15-minute daily Python and SwiftUI study plan for an intermediate developer named Deniz."
)

print(inference.domain)             // .learning
print(inference.domainConfidence)   // e.g. 0.91
print(inference.extractedContext)   // ["duration": "15 min", "level": "Intermediate", "name": "Deniz", "topics": "SwiftUI, Python"]
print(inference.recommendedTheme)   // NotebookFlowTheme.forest

// Generate a complete validated flow + auditable reasoning trace:
let plan = try await agent.planFlow(
    for: "Create a customer satisfaction survey that branches when satisfaction is low."
)

for step in plan.reasoningTrace {
    print("[\(step.kind.rawValue)] \(step.title) — \(step.detail)")
}
```

---

## 3. Post-Completion Outcome Inference (`agent.inferOutcome`)

After a user finishes any `NotebookFlow` (whether static JSON or agent-generated), call `inferOutcome(from:plan:)` to interpret their answers:

```swift
let outcome = await agent.inferOutcome(from: flowResult, plan: plan)

print(outcome.headline)            // "Personalized Survey Blueprint"
print(outcome.predictedSegment)    // "At-Risk Detractor (High Priority)"
print(outcome.summary)             // Synthesis of collected answers
print(outcome.recommendedActions)  // Actionable follow-up recommendations
```

---

## 4. Extending the Agent with Custom Tools (`NotebookFlowAgentTool`)

Register custom tools so the agent can query user entitlements, past activity, or local databases before synthesizing a flow:

```swift
struct AccountContextTool: NotebookFlowAgentTool {
    let name = "accountContext"
    let description = "Reads current subscription tier and team size."

    func shouldInvoke(for request: String, domain: FlowDomain) -> Bool {
        domain == .setupWizard || domain == .onboarding
    }

    func execute(query: String, domain: FlowDomain) async throws -> String {
        "Team plan active (12 seats); SSO configuration available."
    }
}

let agent = NotebookFlowAgent(
    tools: [FlowCatalogAdvisorTool(), AccountContextTool()]
)
```

---

## 5. Automatic Self-Repair for External LLMs

When initialized with a custom `NotebookFlowLLMProvider` (`NotebookFlowAgent(llmProvider: myProvider, maxRepairAttempts: 2)`), if the LLM emits a flow with a broken `next` route or duplicate screen ID, the agent catches the exact `NotebookFlowError`, feeds the diagnostic back to the provider, and repairs the JSON automatically before returning `FlowAgentPlan`.
