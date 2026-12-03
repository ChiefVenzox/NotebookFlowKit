# AI-Generated Flows

NotebookFlowKit can turn natural-language prompts into validated `NotebookFlow` models through a **provider-agnostic** interface.

- **Zero AI SDK dependencies**: No OpenAI, Anthropic, or Gemini SDKs are bundled.
- **Zero hidden network calls**: NotebookFlowKit never transmits data on its own.
- **Swift 6 concurrency ready**: `NotebookFlowLLMProvider`, `NotebookFlowPromptBuilder`, and `NotebookFlowAIGenerator` all conform to `Sendable`.

---

## 1. Conforming to `NotebookFlowLLMProvider`

Implement a single async method returning the model's text output:

```swift
public protocol NotebookFlowLLMProvider: Sendable {
    func generate(prompt: String) async throws -> String
}
```

### Example: Connecting an OpenAI-Compatible Endpoint (`URLSession`)

```swift
import Foundation
import NotebookFlowKit

struct OpenAICompatibleProvider: NotebookFlowLLMProvider {
    let endpoint = URL(string: "https://api.openai.com/v1/chat/completions")!
    let apiKey: String
    let model: String

    func generate(prompt: String) async throws -> String {
        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let body: [String: Any] = [
            "model": model,
            "messages": [["role": "user", "content": prompt]],
            "temperature": 0.2
        ]
        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            throw URLError(.badServerResponse)
        }

        let decoded = try JSONDecoder().decode(CompletionPayload.self, from: data)
        return decoded.choices.first?.message.content ?? ""
    }

    private struct CompletionPayload: Decodable {
        struct Choice: Decodable {
            struct Message: Decodable { let content: String }
            let message: Message
        }
        let choices: [Choice]
    }
}
```

### Example: Local Development with Ollama (`localhost:11434`)

```swift
struct OllamaProvider: NotebookFlowLLMProvider {
    let model: String = "llama3.2"

    func generate(prompt: String) async throws -> String {
        var request = URLRequest(url: URL(string: "http://localhost:11434/api/generate")!)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONSerialization.data(withJSONObject: [
            "model": model,
            "prompt": prompt,
            "stream": false
        ])

        let (data, _) = try await URLSession.shared.data(for: request)
        let json = try JSONSerialization.jsonObject(with: data) as? [String: Any]
        return json?["response"] as? String ?? ""
    }
}
```

---

## 2. Generating and Rendering a Flow in SwiftUI

```swift
import SwiftUI
import NotebookFlowKit

struct GeneratedOnboardingView: View {
    let provider: any NotebookFlowLLMProvider
    @State private var flow: NotebookFlow?
    @State private var errorMessage: String?

    var body: some View {
        Group {
            if let flow {
                NotebookFlowView(flow: flow, theme: .forest) { result in
                    print("Completed generated flow:", result.answers)
                }
            } else if let errorMessage {
                Text(errorMessage).foregroundStyle(.red)
            } else {
                ProgressView("Generating flow…")
            }
        }
        .task {
            let generator = NotebookFlowAIGenerator(provider: provider)
            do {
                flow = try await generator.generateFlow(
                    from: "Create a 4-step onboarding flow for a language study app."
                )
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }
}
```

---

## 3. Built-In Cleaning, Validation & Error Handling

LLMs frequently wrap JSON in ` ```json ... ``` ` fences or add conversational commentary. `NotebookFlowAIGenerator` automatically:

1. Builds a schema-instructed prompt via `NotebookFlowPromptBuilder`.
2. Extracts the first balanced, valid JSON object from the raw text.
3. Decodes `NotebookFlow` and runs `flow.validate()`.

If anything fails, `NotebookFlowAIGenerator` throws a typed `NotebookFlowAIError`:

| Error Case | Cause |
| --- | --- |
| `.providerFailed` | `provider.generate(prompt:)` threw an error (network failure, HTTP error, timeout). |
| `.emptyResponse` | Provider returned an empty or whitespace-only string. |
| `.invalidJSON` | No valid `NotebookFlow` JSON object could be extracted or decoded. |
| `.validationFailed` | JSON decoded, but broke a flow rule (empty screens, duplicate IDs, missing options, or broken `next` route). |
