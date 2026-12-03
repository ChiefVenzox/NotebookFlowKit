# ``NotebookFlowKit``

Render JSON-defined and agent-synthesized onboarding, survey, quiz, setup wizard, and learning flows as native SwiftUI screens powered by on-device Core ML and Apple Foundation Models.

## Overview

`NotebookFlowKit` lets you author multi-step user journeys in plain JSON, Python scripts, Jupyter notebooks, or directly from natural-language user intent via ``NotebookFlowAgent``—with native **Core ML**, **Apple Foundation Models (`FoundationModels`)**, and zero third-party dependencies.

```swift
import SwiftUI
import NotebookFlowKit

struct AgentOnboardingScreen: View {
    var body: some View {
        NotebookFlowAgentView { session in
            print("Inferred Intent:", session.plan.inference.inferredIntent)
            print("Inferred Segment:", session.outcome.predictedSegment)
        }
    }
}
```

### Explore in Xcode

- **Run the Demo App**: Open `Demo/NotebookFlowDemo.xcodeproj` and press **Command-R** (`⌘R`) on an iPhone Simulator or **My Mac**—no code signing setup required.
- **Live Canvas Previews**: Open `Package.swift` and inspect `NotebookFlowView.swift` or `NotebookFlowAgentView.swift` in the Xcode Canvas.
- **Interactive Documentation**: Press **Control-Shift-Command-D** (`⌃⇧⌘D`) in Xcode at any time to browse these guides and symbol references offline.

## Topics

### Essentials

- <doc:GettingStarted>
- ``NotebookFlowView``
- ``NotebookFlowAgentView``
- ``NotebookFlowAgent``
- ``NotebookFlow``
- ``FlowResult``

### Guides & Workflows

- <doc:FlowAgentAndInference>
- <doc:FoundationModelsAndCoreML>
- <doc:JSONFlowFormat>
- <doc:SwiftUIUsage>
- <doc:ConditionalNavigation>
- <doc:Theming>
- <doc:AIGeneratedFlows>
- <doc:PythonJupyterWorkflow>
- <doc:Troubleshooting>

### Agent & Inference Engine

- ``FlowAgentInference``
- ``FlowAgentPlan``
- ``FlowOutcomeInsight``
- ``FlowAgentSessionResult``
- ``FlowAgentStep``
- ``FlowAgentStepKind``
- ``NotebookFlowAgentTool``
- ``FlowCatalogAdvisorTool``
- ``NotebookFlowAgentError``

### Apple Foundation Models

- ``NotebookFlowFoundationModel``
- ``FoundationModelAvailability``
- ``AppleFoundationModelProvider``
- ``AppleFoundationModelFlowSynthesizer``
- ``AdaptiveFlowLLMProvider``
- ``GenerableAgentPlanBlueprint``
- ``GenerableFlowScreenBlueprint``
- ``GenerableFlowRouteEntry``
- ``GenerableOutcomeBlueprint``

### Core ML Integration

- ``FlowDomain``
- ``NotebookFlowCoreMLPredictor``
- ``NotebookFlowCoreMLRunner``
- ``OnDeviceFlowDomainClassifier``
- ``CoreMLRouteResolver``
- ``CoreMLFeatureInput``
- ``CoreMLFlowPrediction``
- ``NotebookFlowCoreMLError``

### Flow Models

- ``FlowScreen``
- ``FlowScreenType``
- ``FlowAnswer``

### Loading & Validation

- ``NotebookFlowLoader``
- ``NotebookFlowError``

### Navigation & State Management

- ``FlowStateManager``
- ``FlowNavigationEvent``

### Styling

- ``NotebookFlowTheme``

### AI Flow Generation

- ``NotebookFlowAIGenerator``
- ``NotebookFlowLLMProvider``
- ``NotebookFlowPromptBuilder``
- ``NotebookFlowAIError``
