# AI Generated Flows

NotebookFlowKit can generate `NotebookFlow` values from natural language prompts through a provider-agnostic LLM interface.

The package does not include an LLM provider and does not depend on OpenAI, Anthropic, Gemini, or any other AI SDK. Apps can connect any provider by conforming to `NotebookFlowLLMProvider`.

## Provider Interface

```swift
public protocol NotebookFlowLLMProvider {
    func generate(prompt: String) async throws -> String
}
```

## Generator Usage

```swift
import NotebookFlowKit

struct MockLLMProvider: NotebookFlowLLMProvider {
    func generate(prompt: String) async throws -> String {
        """
        {
          "name": "Onboarding",
          "screens": [
            {
              "id": "welcome",
              "type": "text",
              "title": "Welcome",
              "next": "goal"
            },
            {
              "id": "goal",
              "type": "choice",
              "title": "What is your main goal?",
              "options": ["Focus", "Fitness", "Learning"],
              "next": "done"
            },
            {
              "id": "done",
              "type": "completion",
              "title": "You're ready"
            }
          ]
        }
        """
    }
}

let generator = NotebookFlowAIGenerator(provider: MockLLMProvider())
let flow = try await generator.generateFlow(
    from: "Create a short onboarding flow for a personal productivity app."
)
```

Render the generated flow with the standard SwiftUI view:

```swift
NotebookFlowView(flow: flow) { result in
    print(result.answers)
}
```

## Validation

The generator asks the provider for strict NotebookFlow JSON, cleans markdown-wrapped responses, extracts the first valid JSON object, decodes it, and runs the standard NotebookFlow validation before returning.

Validation checks include:

- every screen has a unique id
- every route target points to an existing screen id
- choice and multi-choice screens include options
- completion screens are terminal

## Error Cases

`NotebookFlowAIGenerator` throws `NotebookFlowAIError`:

- `invalidJSON`
- `validationFailed`
- `providerFailed`
- `emptyResponse`
