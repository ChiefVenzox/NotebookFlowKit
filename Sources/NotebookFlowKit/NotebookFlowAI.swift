import Foundation

/// Provider-agnostic interface for connecting any local or cloud Large Language Model to ``NotebookFlowAIGenerator``.
///
/// NotebookFlowKit never bundles an AI SDK or sends network traffic on its own. Conform to
/// `NotebookFlowLLMProvider` using `URLSession` or your preferred client SDK to generate flows from prompts:
///
/// ```swift
/// struct MyLLMProvider: NotebookFlowLLMProvider {
///     func generate(prompt: String) async throws -> String {
///         // Forward `prompt` to OpenAI, Anthropic, Gemini, Apple Foundation Models, or Ollama
///         // and return the raw text response.
///     }
/// }
/// ```
public protocol NotebookFlowLLMProvider: Sendable {
    /// Generates a raw string response for the given schema-instructed prompt.
    ///
    /// - Parameter prompt: Full prompt produced by ``NotebookFlowPromptBuilder``.
    /// - Returns: Raw model text containing a NotebookFlow JSON object (markdown fences are stripped automatically).
    func generate(prompt: String) async throws -> String
}

/// Errors thrown during AI-assisted flow generation by ``NotebookFlowAIGenerator``.
public enum NotebookFlowAIError: Error, Equatable, LocalizedError, Sendable {
    /// The model response did not contain a decodable ``NotebookFlow`` JSON object.
    case invalidJSON

    /// The model returned valid JSON, but it failed ``NotebookFlow/validate()`` (for example, a broken `next` target).
    case validationFailed

    /// The underlying ``NotebookFlowLLMProvider`` threw an error while generating a response.
    case providerFailed

    /// The underlying ``NotebookFlowLLMProvider`` returned an empty or whitespace-only string.
    case emptyResponse

    public var errorDescription: String? {
        switch self {
        case .invalidJSON:
            "The LLM response did not contain decodable NotebookFlow JSON."
        case .validationFailed:
            "The generated NotebookFlow JSON failed validation."
        case .providerFailed:
            "The LLM provider failed to generate a response."
        case .emptyResponse:
            "The LLM provider returned an empty response."
        }
    }
}

/// Constructs schema-aware prompts that instruct an LLM to emit valid ``NotebookFlow`` JSON.
public struct NotebookFlowPromptBuilder: Sendable {
    /// Creates a prompt builder with the standard NotebookFlow schema instruction.
    public init() {}

    /// System/schema instruction describing valid ``NotebookFlow`` JSON structure and routing rules.
    public var schemaInstruction: String {
        """
        You generate NotebookFlow JSON for a SwiftUI flow renderer.
        Return only one valid JSON object. Do not include markdown, commentary, code fences, or explanations.

        The JSON object must use this shape:
        {
          "name": "FlowName",
          "screens": [
            {
              "id": "unique_screen_id",
              "type": "text",
              "title": "Screen title",
              "subtitle": "Optional subtitle",
              "next": "next_screen_id"
            }
          ]
        }

        Supported screen types:
        - text: informational screen. Uses id, type, title, optional subtitle, and next unless terminal.
        - choice: single-select screen. Uses id, type, title, non-empty options, and next.
        - multiChoice: multi-select screen. Uses id, type, title, non-empty options, and next.
        - input: text input screen. Uses id, type, title, optional subtitle, optional placeholder, optional required, and next.
        - completion: final terminal screen. Uses id, type, title, and optional subtitle.

        Routing rules:
        - Every screen must have a unique id.
        - Every non-completion screen should define next.
        - next can be a string screen id or an object whose keys are option values and whose values are screen ids.
        - For object next values, use "default" for fallback routing when needed.
        - Every next target must point to an existing screen id.
        - Choice and multiChoice options must not be empty.
        - completion screens should be terminal and should not define next.

        Use only these top-level keys: name, screens.
        Use only these screen keys: id, type, title, subtitle, options, placeholder, next, required.
        """
    }

    /// Combines ``schemaInstruction`` with a natural-language `userPrompt`.
    ///
    /// - Parameter userPrompt: Description of the onboarding, survey, quiz, or setup flow to generate.
    /// - Returns: Complete prompt string ready to send to a ``NotebookFlowLLMProvider``.
    public func buildPrompt(from userPrompt: String) -> String {
        """
        \(schemaInstruction)

        User request:
        \(userPrompt)
        """
    }
}

/// Generates, cleans, decodes, and validates ``NotebookFlow`` definitions from natural-language prompts.
///
/// ```swift
/// let generator = NotebookFlowAIGenerator(provider: myProvider)
/// let flow = try await generator.generateFlow(
///     from: "Create a 4-step onboarding flow for a language learning app."
/// )
/// ```
public struct NotebookFlowAIGenerator: Sendable {
    private let provider: any NotebookFlowLLMProvider
    private let promptBuilder: NotebookFlowPromptBuilder

    /// Creates an AI flow generator backed by `provider`.
    ///
    /// - Parameters:
    ///   - provider: Any type conforming to ``NotebookFlowLLMProvider``.
    ///   - promptBuilder: Prompt builder supplying schema instructions.
    public init(
        provider: any NotebookFlowLLMProvider,
        promptBuilder: NotebookFlowPromptBuilder = NotebookFlowPromptBuilder()
    ) {
        self.provider = provider
        self.promptBuilder = promptBuilder
    }

    #if canImport(FoundationModels)
    /// Creates a generator powered directly by Apple's on-device `SystemLanguageModel` (`FoundationModels`).
    @available(iOS 26.0, macOS 26.0, *)
    public static func appleFoundationModels(
        promptBuilder: NotebookFlowPromptBuilder = NotebookFlowPromptBuilder()
    ) -> NotebookFlowAIGenerator {
        NotebookFlowAIGenerator(
            provider: AppleFoundationModelProvider(),
            promptBuilder: promptBuilder
        )
    }
    #endif

    /// Creates an adaptive generator that uses Apple's on-device `FoundationModels` when available
    /// and automatically falls back to `fallbackProvider` otherwise.
    public static func adaptive(
        fallback fallbackProvider: any NotebookFlowLLMProvider,
        promptBuilder: NotebookFlowPromptBuilder = NotebookFlowPromptBuilder()
    ) -> NotebookFlowAIGenerator {
        NotebookFlowAIGenerator(
            provider: AdaptiveFlowLLMProvider(fallback: fallbackProvider),
            promptBuilder: promptBuilder
        )
    }

    /// Generates and validates a ``NotebookFlow`` from a natural-language description.
    ///
    /// Markdown code fences and surrounding prose are automatically stripped before JSON decoding,
    /// and ``NotebookFlow/validate()`` is run before returning the resulting flow.
    ///
    /// - Parameter userPrompt: Natural-language description of the desired flow.
    /// - Returns: A validated ``NotebookFlow`` ready for ``NotebookFlowView``.
    /// - Throws: ``NotebookFlowAIError`` if generation, JSON extraction, decoding, or validation fails.
    public func generateFlow(from userPrompt: String) async throws -> NotebookFlow {
        let prompt = promptBuilder.buildPrompt(from: userPrompt)
        let response: String

        do {
            response = try await provider.generate(prompt: prompt)
        } catch {
            throw NotebookFlowAIError.providerFailed
        }

        guard !response.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw NotebookFlowAIError.emptyResponse
        }

        let jsonData: Data
        do {
            jsonData = try NotebookFlowJSONCleaner.firstJSONObjectData(from: response)
        } catch let error as NotebookFlowAIError {
            throw error
        } catch {
            throw NotebookFlowAIError.invalidJSON
        }

        let flow: NotebookFlow
        do {
            flow = try JSONDecoder().decode(NotebookFlow.self, from: jsonData)
        } catch {
            throw NotebookFlowAIError.invalidJSON
        }

        do {
            try flow.validate()
        } catch {
            throw NotebookFlowAIError.validationFailed
        }

        return flow
    }
}

enum NotebookFlowJSONCleaner {
    static func firstJSONObjectData(from response: String) throws -> Data {
        guard !response.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw NotebookFlowAIError.emptyResponse
        }

        var searchIndex = response.startIndex
        while searchIndex < response.endIndex,
              let start = response[searchIndex...].firstIndex(of: "{") {
            guard let end = matchingObjectEnd(in: response, from: start) else {
                searchIndex = response.index(after: start)
                continue
            }

            let candidate = String(response[start...end])
            if let data = candidate.data(using: .utf8),
               (try? JSONSerialization.jsonObject(with: data)) != nil {
                return data
            }

            searchIndex = response.index(after: start)
        }

        throw NotebookFlowAIError.invalidJSON
    }

    private static func matchingObjectEnd(in text: String, from start: String.Index) -> String.Index? {
        var index = start
        var depth = 0
        var isInsideString = false
        var isEscaped = false

        while index < text.endIndex {
            let character = text[index]

            if isInsideString {
                if isEscaped {
                    isEscaped = false
                } else if character == "\\" {
                    isEscaped = true
                } else if character == "\"" {
                    isInsideString = false
                }
            } else if character == "\"" {
                isInsideString = true
            } else if character == "{" {
                depth += 1
            } else if character == "}" {
                depth -= 1
                if depth == 0 {
                    return index
                }
            }

            index = text.index(after: index)
        }

        return nil
    }
}
