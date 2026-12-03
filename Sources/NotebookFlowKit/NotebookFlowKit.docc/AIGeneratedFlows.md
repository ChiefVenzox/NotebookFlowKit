# AI-Generated Flows

Generate validated SwiftUI flows from natural-language prompts using any LLM provider.

## Overview

`NotebookFlowKit` includes a provider-agnostic AI pipeline—``NotebookFlowLLMProvider``, ``NotebookFlowPromptBuilder``, and ``NotebookFlowAIGenerator``—with zero SDK lock-in and zero network dependencies inside the package itself.

## How the Pipeline Works

1. ``NotebookFlowPromptBuilder`` wraps your natural-language prompt with strict schema and routing rules.
2. Your ``NotebookFlowLLMProvider`` implementation sends the prompt to OpenAI, Anthropic, Gemini, Ollama, or an on-device model and returns the raw text.
3. ``NotebookFlowAIGenerator`` strips surrounding prose or Markdown code fences, extracts the JSON object, decodes ``NotebookFlow``, and runs ``NotebookFlow/validate()`` before returning.

## Implementing `NotebookFlowLLMProvider` with `URLSession`

```swift
import Foundation
import NotebookFlowKit

struct OpenAIChatProvider: NotebookFlowLLMProvider {
    let apiKey: String
    let model: String = "gpt-4o-mini"

    func generate(prompt: String) async throws -> String {
        var request = URLRequest(url: URL(string: "https://api.openai.com/v1/chat/completions")!)
        request.httpMethod = "POST"
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let payload: [String: Any] = [
            "model": model,
            "messages": [["role": "user", "content": prompt]],
            "temperature": 0.2
        ]
        request.httpBody = try JSONSerialization.data(withJSONObject: payload)

        let (data, _) = try await URLSession.shared.data(for: request)
        let decoded = try JSONDecoder().decode(ChatCompletionResponse.self, from: data)
        return decoded.choices.first?.message.content ?? ""
    }

    private struct ChatCompletionResponse: Decodable {
        struct Choice: Decodable {
            struct Message: Decodable { let content: String }
            let message: Message
        }
        let choices: [Choice]
    }
}
```

## Generating & Rendering in SwiftUI

Because ``NotebookFlowAIGenerator`` and ``NotebookFlow`` conform to `Sendable`, they integrate cleanly with Swift 6 concurrency:

```swift
let generator = NotebookFlowAIGenerator(provider: myProvider)
let flow = try await generator.generateFlow(
    from: "Create a 4-screen onboarding flow for a meditation timer app."
)
```

Pass the resulting `flow` straight to ``NotebookFlowView``.
