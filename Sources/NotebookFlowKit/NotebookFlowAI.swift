import Foundation

public protocol NotebookFlowLLMProvider {
    func generate(prompt: String) async throws -> String
}

public enum NotebookFlowAIError: Error, Equatable, LocalizedError, Sendable {
    case invalidJSON
    case validationFailed
    case providerFailed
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

public struct NotebookFlowPromptBuilder: Sendable {
    public init() {}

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

    public func buildPrompt(from userPrompt: String) -> String {
        """
        \(schemaInstruction)

        User request:
        \(userPrompt)
        """
    }
}

public struct NotebookFlowAIGenerator {
    private let provider: any NotebookFlowLLMProvider
    private let promptBuilder: NotebookFlowPromptBuilder
    private let decoder: JSONDecoder

    public init(
        provider: any NotebookFlowLLMProvider,
        promptBuilder: NotebookFlowPromptBuilder = NotebookFlowPromptBuilder(),
        decoder: JSONDecoder = JSONDecoder()
    ) {
        self.provider = provider
        self.promptBuilder = promptBuilder
        self.decoder = decoder
    }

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
            flow = try decoder.decode(NotebookFlow.self, from: jsonData)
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
