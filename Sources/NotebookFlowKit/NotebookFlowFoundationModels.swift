import Foundation
#if canImport(FoundationModels)
import FoundationModels
#endif

/// Cross-platform availability snapshot for Apple's on-device `FoundationModels` framework (`SystemLanguageModel.default`).
///
/// Check ``NotebookFlowFoundationModel/currentAvailability`` before invoking on-device Apple Intelligence
/// directly, or use ``NotebookFlowAgent`` / ``AdaptiveFlowLLMProvider`` to fall back automatically when
/// Apple Intelligence is unavailable or disabled.
public enum FoundationModelAvailability: Equatable, Sendable {
    /// Apple Intelligence and `SystemLanguageModel.default` are ready on this device.
    case available

    /// Current hardware does not support Apple Intelligence.
    case deviceNotEligible

    /// Device supports Apple Intelligence, but the user has not enabled it in System Settings.
    case appleIntelligenceNotEnabled

    /// On-device model weights are still downloading or preparing.
    case modelNotReady

    /// Current OS version is older than iOS 26.0 / macOS 26.0 or lacks the `FoundationModels` framework.
    case unsupportedOS

    /// Unavailable for another system-reported reason.
    case unavailable(String)

    /// `true` only when `.available`.
    public var isAvailable: Bool {
        if case .available = self { return true }
        return false
    }

    /// Concise, user-facing explanation of the availability state.
    public var statusDescription: String {
        switch self {
        case .available:
            "Apple Foundation Models (on-device LLM) is ready."
        case .deviceNotEligible:
            "This device is not eligible for Apple Intelligence."
        case .appleIntelligenceNotEnabled:
            "Apple Intelligence is turned off in Settings."
        case .modelNotReady:
            "The on-device Apple Intelligence model is still preparing."
        case .unsupportedOS:
            "Apple Foundation Models requires iOS 26+ or macOS 26+."
        case .unavailable(let detail):
            "Apple Foundation Models is unavailable (\(detail))."
        }
    }
}

/// Entry point for inspecting and configuring Apple's on-device `FoundationModels` integration in `NotebookFlowKit`.
public enum NotebookFlowFoundationModel {
    /// Returns the live runtime availability of `SystemLanguageModel.default` on the current device.
    public static var currentAvailability: FoundationModelAvailability {
        #if canImport(FoundationModels)
        if #available(iOS 26.0, macOS 26.0, *) {
            switch SystemLanguageModel.default.availability {
            case .available:
                return .available
            case .unavailable(.deviceNotEligible):
                return .deviceNotEligible
            case .unavailable(.appleIntelligenceNotEnabled):
                return .appleIntelligenceNotEnabled
            case .unavailable(.modelNotReady):
                return .modelNotReady
            case .unavailable(let reason):
                return .unavailable(String(describing: reason))
            @unknown default:
                return .unavailable("Unknown system state")
            }
        }
        #endif
        return .unsupportedOS
    }
}

#if canImport(FoundationModels)

/// `NotebookFlowLLMProvider` backed by Apple's private, zero-cost, on-device `SystemLanguageModel` (`FoundationModels`).
///
/// ```swift
/// if #available(iOS 26.0, macOS 26.0, *) {
///     let generator = NotebookFlowAIGenerator(provider: AppleFoundationModelProvider())
///     let flow = try await generator.generateFlow(
///         from: "Create a 4-step mindfulness onboarding flow."
///     )
/// }
/// ```
@available(iOS 26.0, macOS 26.0, *)
public struct AppleFoundationModelProvider: NotebookFlowLLMProvider, Sendable {
    /// System instructions supplied to each `LanguageModelSession`.
    public let systemInstructions: String

    /// Creates an on-device Apple Foundation Models provider.
    ///
    /// - Parameter systemInstructions: System instructions guiding the `LanguageModelSession`.
    public init(
        systemInstructions: String = """
        You are an expert Apple UX architect generating valid NotebookFlow JSON and concise user inferences.
        Follow every schema rule strictly.
        """
    ) {
        self.systemInstructions = systemInstructions
    }

    public func generate(prompt: String) async throws -> String {
        guard case .available = SystemLanguageModel.default.availability else {
            throw NotebookFlowAIError.providerFailed
        }

        let session = LanguageModelSession(instructions: systemInstructions)
        let response = try await session.respond(to: prompt)
        return response.content
    }
}

/// Guided-generation route entry synthesized by Apple's `@Generable` constrained decoding engine.
@available(iOS 26.0, macOS 26.0, *)
@Generable
public struct GenerableFlowRouteEntry: Sendable {
    @Guide(description: "Exact option label or input text that triggers this conditional branch, or 'default' for fallback.")
    public var answerKey: String

    @Guide(description: "Target screen id that exists in the screens list.")
    public var targetScreenID: String
}

/// Guided-generation screen blueprint synthesized via Apple's `@Generable` macro.
@available(iOS 26.0, macOS 26.0, *)
@Generable
public struct GenerableFlowScreenBlueprint: Sendable {
    @Guide(description: "Unique snake_case identifier for this screen, such as 'welcome', 'goal', or 'done'.")
    public var id: String

    @Guide(description: "One of: text, choice, multiChoice, input, completion.")
    public var type: String

    @Guide(description: "Clear, concise headline shown to the user.")
    public var title: String

    @Guide(description: "Optional helpful subtitle shown below the title.")
    public var subtitle: String?

    @Guide(description: "Selectable option labels when type is choice or multiChoice; empty for other types.")
    public var options: [String]

    @Guide(description: "Optional placeholder hint when type is input.")
    public var placeholder: String?

    @Guide(description: "Default next screen id for linear navigation or fallback routing; nil on completion screens.")
    public var nextScreenID: String?

    @Guide(description: "Optional conditional routes mapping specific option values to target screen ids.")
    public var conditionalRoutes: [GenerableFlowRouteEntry]

    @Guide(description: "True if the user must answer before continuing; false if optional or informational.")
    public var required: Bool
}

/// Complete structured agent inference + flow blueprint generated in one constrained pass by Apple `FoundationModels`.
@available(iOS 26.0, macOS 26.0, *)
@Generable
public struct GenerableAgentPlanBlueprint: Sendable {
    @Guide(description: "Concise PascalCase name for the generated flow, such as 'FitnessOnboarding'.")
    public var flowName: String

    @Guide(description: "One-sentence summary of what the user wants to accomplish.")
    public var inferredIntent: String

    @Guide(description: "Tone of the experience, such as 'friendly', 'focused', 'encouraging', or 'diagnostic'.")
    public var suggestedTone: String

    @Guide(description: "2 to 4 concrete inferences deduced from the user's request.")
    public var keyAssumptions: [String]

    @Guide(description: "Ordered list of screens forming a complete valid flow ending with a completion screen.")
    public var screens: [GenerableFlowScreenBlueprint]

    /// Converts the `@Generable` blueprint into a standard ``NotebookFlow``.
    public func toNotebookFlow() -> NotebookFlow {
        let convertedScreens = screens.map { bp -> FlowScreen in
            let normalizedType: FlowScreenType = switch bp.type.lowercased() {
            case "choice", "single_choice", "singlechoice": .choice
            case "multichoice", "multi_choice", "multi": .multiChoice
            case "input", "text_input", "textinput": .input
            case "completion", "done": .completion
            default: .text
            }

            var routeDict: [String: String] = [:]
            var fallbackNext = bp.nextScreenID
            for entry in bp.conditionalRoutes {
                if entry.answerKey == "default" {
                    fallbackNext = entry.targetScreenID
                } else if !entry.answerKey.isEmpty, !entry.targetScreenID.isEmpty {
                    routeDict[entry.answerKey] = entry.targetScreenID
                }
            }

            let safeOptions: [String]
            if (normalizedType == .choice || normalizedType == .multiChoice), bp.options.isEmpty {
                safeOptions = ["Option A", "Option B"]
            } else {
                safeOptions = bp.options
            }

            return FlowScreen(
                id: bp.id,
                type: normalizedType,
                title: bp.title,
                subtitle: bp.subtitle,
                options: safeOptions,
                placeholder: bp.placeholder,
                next: normalizedType == .completion ? nil : fallbackNext,
                routes: normalizedType == .completion ? [:] : routeDict,
                required: bp.required
            )
        }

        return NotebookFlow(
            name: flowName.isEmpty ? "GeneratedFlow" : flowName,
            screens: convertedScreens
        )
    }
}

/// Structured post-completion outcome insight generated via Apple's `@Generable` macro.
@available(iOS 26.0, macOS 26.0, *)
@Generable
public struct GenerableOutcomeBlueprint: Sendable {
    @Guide(description: "Short headline summarizing the user's profile or outcome.")
    public var headline: String

    @Guide(description: "Concise segment label such as 'Focused Builder' or 'Guided Beginner'.")
    public var predictedSegment: String

    @Guide(description: "2-sentence synthesis explaining what the user's answers indicate.")
    public var summary: String

    @Guide(description: "2 to 4 actionable recommendations tailored to the user's collected answers.")
    public var recommendedActions: [String]
}

/// High-assurance flow & inference synthesizer powered by Apple `FoundationModels` `@Generable` constrained decoding.
@available(iOS 26.0, macOS 26.0, *)
public struct AppleFoundationModelFlowSynthesizer: Sendable {
    public init() {}

    /// Synthesizes a structured ``GenerableAgentPlanBlueprint`` from `userRequest` and optional tool context.
    public func synthesizePlan(
        for userRequest: String,
        domain: FlowDomain,
        toolContext: String = ""
    ) async throws -> GenerableAgentPlanBlueprint {
        guard case .available = SystemLanguageModel.default.availability else {
            throw NotebookFlowAIError.providerFailed
        }

        let instructions = """
        You are the NotebookFlowKit on-device UX and inference agent.
        Infer the user's true goal, tone, and assumptions, then design a cohesive SwiftUI flow.
        Rules:
        - Every screen id must be unique.
        - Every non-completion screen must set nextScreenID (and optional conditionalRoutes) pointing to an existing screen id.
        - Choice and multiChoice screens must provide 2 to 5 concise options.
        - End the flow with a 'completion' screen whose nextScreenID is nil.
        """

        let session = LanguageModelSession(instructions: instructions)
        let prompt = """
        Detected domain: \(domain.displayTitle)
        \(toolContext.isEmpty ? "" : "Context from tools:\n\(toolContext)\n")
        User request:
        \(userRequest)
        """

        let response = try await session.respond(
            to: prompt,
            generating: GenerableAgentPlanBlueprint.self
        )
        return response.content
    }

    /// Infers a structured ``GenerableOutcomeBlueprint`` from a completed ``FlowResult``.
    public func synthesizeOutcome(
        from result: FlowResult,
        originalIntent: String
    ) async throws -> GenerableOutcomeBlueprint {
        guard case .available = SystemLanguageModel.default.availability else {
            throw NotebookFlowAIError.providerFailed
        }

        let session = LanguageModelSession(
            instructions: "Analyze completed user onboarding or survey answers and deduce actionable personalization insights."
        )
        let formattedAnswers = result.answers
            .sorted(by: { $0.key < $1.key })
            .map { "\($0.key): \($0.value.description)" }
            .joined(separator: "\n")

        let prompt = """
        Flow: \(result.flowName)
        Original intent: \(originalIntent)
        Collected answers:
        \(formattedAnswers.isEmpty ? "(No interactive answers recorded)" : formattedAnswers)
        """

        let response = try await session.respond(
            to: prompt,
            generating: GenerableOutcomeBlueprint.self
        )
        return response.content
    }
}

#endif

/// `NotebookFlowLLMProvider` that automatically prefers Apple's on-device `FoundationModels` when available
/// at runtime and seamlessly falls back to `fallbackProvider` on older OS versions, simulators, or unsupported devices.
public struct AdaptiveFlowLLMProvider: NotebookFlowLLMProvider, Sendable {
    private let fallbackProvider: any NotebookFlowLLMProvider

    /// Creates an adaptive provider with a fallback `NotebookFlowLLMProvider`.
    public init(fallback fallbackProvider: any NotebookFlowLLMProvider) {
        self.fallbackProvider = fallbackProvider
    }

    public func generate(prompt: String) async throws -> String {
        #if canImport(FoundationModels)
        if #available(iOS 26.0, macOS 26.0, *),
           NotebookFlowFoundationModel.currentAvailability.isAvailable {
            let onDevice = AppleFoundationModelProvider()
            if let output = try? await onDevice.generate(prompt: prompt),
               !output.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                return output
            }
        }
        #endif
        return try await fallbackProvider.generate(prompt: prompt)
    }
}
