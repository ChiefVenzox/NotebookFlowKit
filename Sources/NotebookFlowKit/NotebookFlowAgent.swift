import Foundation

/// A tool that ``NotebookFlowAgent`` can invoke while reasoning about a user's request.
///
/// Register custom tools to let the agent inspect user profile metadata, feature flags,
/// product catalogs, or custom Core ML models during flow planning.
public protocol NotebookFlowAgentTool: Sendable {
    /// Short identifier for the tool (for example, `"flowCatalogAdvisor"`).
    var name: String { get }

    /// Human-readable description of when and why the agent uses this tool.
    var description: String { get }

    /// Determines whether this tool is relevant for the given request and classified domain.
    func shouldInvoke(for request: String, domain: FlowDomain) -> Bool

    /// Executes the tool and returns textual context that informs inference and flow synthesis.
    func execute(query: String, domain: FlowDomain) async throws -> String
}

public extension NotebookFlowAgentTool {
    func shouldInvoke(for request: String, domain: FlowDomain) -> Bool {
        true
    }
}

/// Built-in advisory tool that supplies domain-tested UX guidelines to ``NotebookFlowAgent``.
public struct FlowCatalogAdvisorTool: NotebookFlowAgentTool {
    public let name = "flowCatalogAdvisor"
    public let description = "Provides UX structure and screen progression guidelines for the detected flow domain."

    public init() {}

    public func execute(query: String, domain: FlowDomain) async throws -> String {
        switch domain {
        case .onboarding:
            "Recommended pattern: warm welcome -> primary goal choice -> personalization input -> completion summary."
        case .survey:
            "Recommended pattern: multi-choice topic check -> satisfaction or priority choice -> optional open feedback -> thank-you completion."
        case .quiz:
            "Recommended pattern: brief intro -> knowledge-check choice screens -> confidence self-rating -> scored completion."
        case .setupWizard:
            "Recommended pattern: workspace/project naming -> feature checklist -> environment branch -> ready completion."
        case .learning:
            "Recommended pattern: experience level choice (branching for beginners) -> daily study cadence -> subject multi-choice -> study plan completion."
        case .wellness:
            "Recommended pattern: gentle check-in -> current experience or constraint choice (branching on injury/beginner) -> session duration -> calm completion."
        case .productivity:
            "Recommended pattern: focus objective -> distraction blocker preferences -> daily schedule block -> workspace ready completion."
        }
    }
}

/// Stage classification inside an agent's reasoning trace.
public enum FlowAgentStepKind: String, Codable, Equatable, Sendable {
    case perception
    case coreMLClassification
    case toolCall
    case inference
    case flowSynthesis
    case validation
    case selfRepair
    case outcomeInference
}

/// A single auditable reasoning step recorded by ``NotebookFlowAgent``.
public struct FlowAgentStep: Codable, Equatable, Identifiable, Sendable {
    /// Stable step identifier.
    public let id: String

    /// Category of reasoning work performed.
    public let kind: FlowAgentStepKind

    /// Short summary title of the step.
    public let title: String

    /// Detailed explanation of inputs, scores, or decisions made during this step.
    public let detail: String

    public init(id: String = UUID().uuidString, kind: FlowAgentStepKind, title: String, detail: String) {
        self.id = id
        self.kind = kind
        self.title = title
        self.detail = detail
    }
}

/// Structured understanding deduced by ``NotebookFlowAgent`` from a natural-language user statement.
public struct FlowAgentInference: Codable, Equatable, Sendable {
    /// Original natural-language request provided by the user.
    public let userRequest: String

    /// Concise statement of what the user wants to achieve.
    public let inferredIntent: String

    /// Flow category classified by Core ML.
    public let domain: FlowDomain

    /// Core ML confidence for ``domain`` (`0.0...1.0`).
    public let domainConfidence: Double

    /// Full Core ML probability distribution across ``FlowDomain`` labels.
    public let domainProbabilities: [String: Double]

    /// Recommended copywriting tone (for example, `"encouraging"`, `"focused"`, or `"diagnostic"`).
    public let suggestedTone: String

    /// `true` when the agent inferred that conditional answer-based branching is appropriate.
    public let requiresBranching: Bool

    /// Recommended number of screens for the flow (`2...8`).
    public let estimatedScreenCount: Int

    /// Preset name (`"basic"`, `"ocean"`, `"forest"`, or `"warm"`) selected for the flow.
    public let recommendedThemeName: String

    /// Key-value signals extracted directly from the user's phrasing (such as name, experience level, or duration).
    public let extractedContext: [String: String]

    /// Pre-populated ``FlowAnswer`` values inferred from the user's statement, keyed by screen ID.
    public let extractedAnswers: [String: FlowAnswer]

    /// Explicit design assumptions deduced from the user's prompt.
    public let keyAssumptions: [String]

    /// Description of the intelligence backend that produced this inference.
    public let activeBackend: String

    /// Resolves ``recommendedThemeName`` to a ``NotebookFlowTheme`` value.
    public var recommendedTheme: NotebookFlowTheme {
        switch recommendedThemeName.lowercased() {
        case "ocean": .ocean
        case "forest": .forest
        case "warm": .warm
        default: .basic
        }
    }

    public init(
        userRequest: String,
        inferredIntent: String,
        domain: FlowDomain,
        domainConfidence: Double,
        domainProbabilities: [String: Double],
        suggestedTone: String,
        requiresBranching: Bool,
        estimatedScreenCount: Int,
        recommendedThemeName: String,
        extractedContext: [String: String],
        extractedAnswers: [String: FlowAnswer],
        keyAssumptions: [String],
        activeBackend: String
    ) {
        self.userRequest = userRequest
        self.inferredIntent = inferredIntent
        self.domain = domain
        self.domainConfidence = domainConfidence
        self.domainProbabilities = domainProbabilities
        self.suggestedTone = suggestedTone
        self.requiresBranching = requiresBranching
        self.estimatedScreenCount = estimatedScreenCount
        self.recommendedThemeName = recommendedThemeName
        self.extractedContext = extractedContext
        self.extractedAnswers = extractedAnswers
        self.keyAssumptions = keyAssumptions
        self.activeBackend = activeBackend
    }
}

/// Complete output of ``NotebookFlowAgent/planFlow(for:)``, pairing structured ``FlowAgentInference``
/// with a validated ``NotebookFlow`` and an auditable ``reasoningTrace``.
public struct FlowAgentPlan: Codable, Equatable, Sendable {
    /// Structured intent, Core ML domain classification, and extracted context.
    public let inference: FlowAgentInference

    /// Validated flow ready to render in ``NotebookFlowView``.
    public let flow: NotebookFlow

    /// Ordered reasoning steps executed to produce this plan.
    public let reasoningTrace: [FlowAgentStep]

    public init(inference: FlowAgentInference, flow: NotebookFlow, reasoningTrace: [FlowAgentStep]) {
        self.inference = inference
        self.flow = flow
        self.reasoningTrace = reasoningTrace
    }
}

/// Actionable post-flow personalization insight inferred after a user completes a ``NotebookFlow``.
public struct FlowOutcomeInsight: Codable, Equatable, Sendable {
    /// Short headline describing the deduced user profile or outcome.
    public let headline: String

    /// Segment or persona label inferred from the collected answers.
    public let predictedSegment: String

    /// Natural-language explanation synthesizing the user's answers.
    public let summary: String

    /// Confidence score (`0.0...1.0`) from Core ML and rule agreement.
    public let confidence: Double

    /// Concrete next actions recommended for the user or host application.
    public let recommendedActions: [String]

    public init(
        headline: String,
        predictedSegment: String,
        summary: String,
        confidence: Double,
        recommendedActions: [String]
    ) {
        self.headline = headline
        self.predictedSegment = predictedSegment
        self.summary = summary
        self.confidence = confidence
        self.recommendedActions = recommendedActions
    }
}

/// Combined payload delivered when an interactive ``NotebookFlowAgentView`` session finishes.
public struct FlowAgentSessionResult: Codable, Equatable, Sendable {
    /// Initial agent plan and inference produced from the user's natural-language request.
    public let plan: FlowAgentPlan

    /// Raw answers collected while the user navigated the generated flow.
    public let flowResult: FlowResult

    /// Post-completion insight deduced from the collected answers.
    public let outcome: FlowOutcomeInsight

    public init(plan: FlowAgentPlan, flowResult: FlowResult, outcome: FlowOutcomeInsight) {
        self.plan = plan
        self.flowResult = flowResult
        self.outcome = outcome
    }
}

/// Errors thrown by ``NotebookFlowAgent``.
public enum NotebookFlowAgentError: Error, Equatable, LocalizedError, Sendable {
    /// The user's natural-language request was empty or whitespace-only.
    case emptyRequest

    /// Flow synthesis failed validation even after automatic self-repair attempts.
    case synthesisValidationFailed(String)

    public var errorDescription: String? {
        switch self {
        case .emptyRequest:
            "Please describe what you want the flow agent to create or personalize."
        case .synthesisValidationFailed(let reason):
            "The flow agent could not produce a valid flow: \(reason)"
        }
    }
}

/// Autonomous reasoning and flow-synthesis agent combining **Core ML**, **Apple Foundation Models**,
/// extensible **Agent Tools**, and deterministic on-device fallback planning.
///
/// Give `NotebookFlowAgent` a natural-language statement of what a user or product team wants.
/// The agent:
/// 1. Classifies domain and intent probabilities on-device via Core ML (``NotebookFlowCoreMLPredictor``).
/// 2. Extracts explicit user preferences, constraints, branching cues, and pre-populated answers.
/// 3. Invokes registered ``NotebookFlowAgentTool`` instances to gather contextual guidance.
/// 4. Synthesizes and validates a personalized ``NotebookFlow`` (using Apple's on-device `FoundationModels`
///    when available, a custom ``NotebookFlowLLMProvider`` with automatic validation self-repair, or
///    its built-in on-device heuristic planner).
/// 5. Infers post-completion ``FlowOutcomeInsight`` recommendations once the user finishes the flow.
///
/// ```swift
/// let agent = NotebookFlowAgent()
/// let plan = try await agent.planFlow(
///     for: "I want a 15-minute daily Python & SwiftUI study plan for an intermediate learner named Deniz."
/// )
/// print(plan.inference.inferredIntent)
/// print(plan.inference.domain) // .learning
/// ```
public struct NotebookFlowAgent: Sendable {
    private let llmProvider: (any NotebookFlowLLMProvider)?
    private let coreMLPredictor: any NotebookFlowCoreMLPredictor
    private let tools: [any NotebookFlowAgentTool]
    private let preferAppleFoundationModels: Bool
    private let maxRepairAttempts: Int

    /// Creates a new flow agent.
    ///
    /// - Parameters:
    ///   - llmProvider: Optional custom LLM provider. When `nil`, the agent uses Apple's on-device `FoundationModels` when available and falls back to its built-in on-device heuristic planner.
    ///   - coreMLPredictor: Core ML predictor used for intent/domain classification and outcome scoring (`OnDeviceFlowDomainClassifier()` by default, or pass a ``NotebookFlowCoreMLRunner``).
    ///   - tools: Tools available to the agent during planning (`[FlowCatalogAdvisorTool()]` by default).
    ///   - preferAppleFoundationModels: When `true` and `llmProvider` is `nil`, automatically uses Apple's `SystemLanguageModel` on eligible iOS 26+ / macOS 26+ devices.
    ///   - maxRepairAttempts: Number of automatic self-repair retries when an external LLM emits invalid flow routes.
    public init(
        llmProvider: (any NotebookFlowLLMProvider)? = nil,
        coreMLPredictor: any NotebookFlowCoreMLPredictor = OnDeviceFlowDomainClassifier(),
        tools: [any NotebookFlowAgentTool] = [FlowCatalogAdvisorTool()],
        preferAppleFoundationModels: Bool = true,
        maxRepairAttempts: Int = 1
    ) {
        self.llmProvider = llmProvider
        self.coreMLPredictor = coreMLPredictor
        self.tools = tools
        self.preferAppleFoundationModels = preferAppleFoundationModels
        self.maxRepairAttempts = max(0, maxRepairAttempts)
    }

    /// Analyzes a natural-language request and returns structured ``FlowAgentInference`` without generating screens.
    public func infer(from userRequest: String) async throws -> FlowAgentInference {
        let trimmed = userRequest.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            throw NotebookFlowAgentError.emptyRequest
        }

        let (domain, prediction) = await classifyDomain(for: trimmed)
        let signals = Self.extractSignals(from: trimmed, domain: domain)

        return FlowAgentInference(
            userRequest: trimmed,
            inferredIntent: signals.intentSummary,
            domain: domain,
            domainConfidence: prediction.confidence,
            domainProbabilities: prediction.probabilities,
            suggestedTone: signals.tone,
            requiresBranching: signals.requiresBranching,
            estimatedScreenCount: signals.estimatedScreens,
            recommendedThemeName: domain.suggestedThemeName,
            extractedContext: signals.context,
            extractedAnswers: signals.prefilledAnswers,
            keyAssumptions: signals.assumptions,
            activeBackend: resolveActiveBackendLabel()
        )
    }

    /// Runs the full perception -> Core ML -> tool consultation -> inference -> synthesis -> validation loop.
    public func planFlow(for userRequest: String) async throws -> FlowAgentPlan {
        let trimmed = userRequest.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            throw NotebookFlowAgentError.emptyRequest
        }

        var trace: [FlowAgentStep] = []

        // Stage 1: Perception & signal extraction
        let (domain, prediction) = await classifyDomain(for: trimmed)
        let signals = Self.extractSignals(from: trimmed, domain: domain)

        trace.append(
            FlowAgentStep(
                id: "step_perception",
                kind: .perception,
                title: "Parsed User Request & Signals",
                detail: signals.context.isEmpty
                    ? "Analyzed natural-language goal (\(trimmed.count) chars); branching=\(signals.requiresBranching)."
                    : "Extracted signals: \(signals.context.map { "\($0.key)=\($0.value)" }.sorted().joined(separator: ", "))."
            )
        )

        let confidencePercent = Int((prediction.confidence * 100).rounded())
        trace.append(
            FlowAgentStep(
                id: "step_coreml",
                kind: .coreMLClassification,
                title: "Classified Domain via \(prediction.engineName)",
                detail: "Predicted '\(domain.displayTitle)' (\(confidencePercent)% confidence)."
            )
        )

        // Stage 2: Tool consultation
        var toolOutputs: [String] = []
        for tool in tools where tool.shouldInvoke(for: trimmed, domain: domain) {
            if let output = try? await tool.execute(query: trimmed, domain: domain), !output.isEmpty {
                toolOutputs.append("[\(tool.name)] \(output)")
                trace.append(
                    FlowAgentStep(
                        id: "step_tool_\(tool.name)",
                        kind: .toolCall,
                        title: "Consulted Tool '\(tool.name)'",
                        detail: output
                    )
                )
            }
        }
        let combinedToolContext = toolOutputs.joined(separator: "\n")

        // Stage 3 & 4: Synthesis + Validation (+ Self-Repair if needed)
        var synthesizedFlow: NotebookFlow?
        var inferredIntent = signals.intentSummary
        var suggestedTone = signals.tone
        var assumptions = signals.assumptions
        var backendUsed = "On-Device Core ML + Heuristic Planner"

        // Path A: Apple Foundation Models (@Generable guided generation) when available and no custom provider overrides it
        #if canImport(FoundationModels)
        if llmProvider == nil,
           preferAppleFoundationModels,
           #available(iOS 26.0, macOS 26.0, *),
           NotebookFlowFoundationModel.currentAvailability.isAvailable {
            let synthesizer = AppleFoundationModelFlowSynthesizer()
            if let blueprint = try? await synthesizer.synthesizePlan(
                for: trimmed,
                domain: domain,
                toolContext: combinedToolContext
            ) {
                let candidate = blueprint.toNotebookFlow()
                if (try? candidate.validate()) != nil {
                    synthesizedFlow = candidate
                    if !blueprint.inferredIntent.isEmpty { inferredIntent = blueprint.inferredIntent }
                    if !blueprint.suggestedTone.isEmpty { suggestedTone = blueprint.suggestedTone }
                    if !blueprint.keyAssumptions.isEmpty { assumptions = blueprint.keyAssumptions }
                    backendUsed = "Apple Foundation Models + Core ML"
                    trace.append(
                        FlowAgentStep(
                            id: "step_foundation_models",
                            kind: .flowSynthesis,
                            title: "Synthesized Flow with Apple Foundation Models",
                            detail: "Generated '\(candidate.name)' (\(candidate.screens.count) screens) using @Generable guided decoding."
                        )
                    )
                }
            }
        }
        #endif

        // Path B: Custom NotebookFlowLLMProvider with automatic validation self-repair
        if synthesizedFlow == nil, let provider = llmProvider {
            backendUsed = "Custom LLM + Core ML"
            let promptBuilder = NotebookFlowPromptBuilder()
            let enrichedRequest = """
            \(trimmed)

            Agent analysis:
            - Classified domain: \(domain.displayTitle)
            - Tone: \(suggestedTone)
            - Include conditional branching: \(signals.requiresBranching)
            \(combinedToolContext.isEmpty ? "" : "- Tool guidance: \(combinedToolContext)")
            """

            var currentPrompt = promptBuilder.buildPrompt(from: enrichedRequest)
            var lastErrorDescription = "Unknown validation error"

            for attempt in 0...maxRepairAttempts {
                do {
                    let rawResponse = try await provider.generate(prompt: currentPrompt)
                    let jsonData = try NotebookFlowJSONCleaner.firstJSONObjectData(from: rawResponse)
                    let candidate = try JSONDecoder().decode(NotebookFlow.self, from: jsonData)
                    try candidate.validate()
                    synthesizedFlow = candidate
                    trace.append(
                        FlowAgentStep(
                            id: "step_llm_synthesis_\(attempt)",
                            kind: attempt == 0 ? .flowSynthesis : .selfRepair,
                            title: attempt == 0 ? "Synthesized Flow via LLM Provider" : "Repaired Flow on Attempt \(attempt + 1)",
                            detail: "Produced valid flow '\(candidate.name)' (\(candidate.screens.count) screens)."
                        )
                    )
                    break
                } catch {
                    lastErrorDescription = error.localizedDescription
                    if attempt < maxRepairAttempts {
                        trace.append(
                            FlowAgentStep(
                                id: "step_repair_notice_\(attempt)",
                                kind: .selfRepair,
                                title: "Detected Invalid LLM Draft — Self-Repairing",
                                detail: lastErrorDescription
                            )
                        )
                        currentPrompt = """
                        \(promptBuilder.schemaInstruction)

                        Your previous response failed validation with error:
                        \(lastErrorDescription)

                        Fix every screen id and next/route target and return only one valid JSON object for:
                        \(trimmed)
                        """
                    } else {
                        throw NotebookFlowAgentError.synthesisValidationFailed(lastErrorDescription)
                    }
                }
            }
        }

        // Path C: Always-available deterministic on-device planner
        if synthesizedFlow == nil {
            let planned = Self.buildHeuristicFlow(for: trimmed, domain: domain, signals: signals)
            try planned.validate()
            synthesizedFlow = planned
            trace.append(
                FlowAgentStep(
                    id: "step_heuristic_synthesis",
                    kind: .flowSynthesis,
                    title: "Synthesized Personalized On-Device Flow",
                    detail: "Built '\(planned.name)' (\(planned.screens.count) screens) tailored to \(domain.displayTitle)."
                )
            )
        }

        guard let finalFlow = synthesizedFlow else {
            throw NotebookFlowAgentError.synthesisValidationFailed("No flow was generated.")
        }

        try finalFlow.validate()

        let reconciledAnswers = Self.reconcilePrefilledAnswers(signals.prefilledAnswers, with: finalFlow)

        trace.append(
            FlowAgentStep(
                id: "step_inference",
                kind: .inference,
                title: "Finalized Intent & User Assumptions",
                detail: inferredIntent
            )
        )

        trace.append(
            FlowAgentStep(
                id: "step_validation",
                kind: .validation,
                title: "Verified Structural Graph Integrity",
                detail: "Validated \(finalFlow.screens.count) unique screens and all routing edges."
            )
        )

        let inference = FlowAgentInference(
            userRequest: trimmed,
            inferredIntent: inferredIntent,
            domain: domain,
            domainConfidence: prediction.confidence,
            domainProbabilities: prediction.probabilities,
            suggestedTone: suggestedTone,
            requiresBranching: finalFlow.screens.contains { !$0.routes.isEmpty },
            estimatedScreenCount: finalFlow.screens.count,
            recommendedThemeName: domain.suggestedThemeName,
            extractedContext: signals.context,
            extractedAnswers: reconciledAnswers,
            keyAssumptions: assumptions,
            activeBackend: backendUsed
        )

        return FlowAgentPlan(
            inference: inference,
            flow: finalFlow,
            reasoningTrace: trace
        )
    }

    /// Deduces a structured ``FlowOutcomeInsight`` from a user's completed ``FlowResult``.
    public func inferOutcome(
        from result: FlowResult,
        plan: FlowAgentPlan? = nil
    ) async -> FlowOutcomeInsight {
        let prediction = try? await coreMLPredictor.predict(result: result)
        let confidence = prediction?.confidence ?? plan?.inference.domainConfidence ?? 0.85
        let domain = plan?.inference.domain
            ?? prediction.flatMap { FlowDomain(rawValue: $0.label) }
            ?? .onboarding

        #if canImport(FoundationModels)
        if llmProvider == nil,
           preferAppleFoundationModels,
           #available(iOS 26.0, macOS 26.0, *),
           NotebookFlowFoundationModel.currentAvailability.isAvailable {
            let synthesizer = AppleFoundationModelFlowSynthesizer()
            if let generated = try? await synthesizer.synthesizeOutcome(
                from: result,
                originalIntent: plan?.inference.inferredIntent ?? result.flowName
            ) {
                return FlowOutcomeInsight(
                    headline: generated.headline,
                    predictedSegment: generated.predictedSegment,
                    summary: generated.summary,
                    confidence: confidence,
                    recommendedActions: generated.recommendedActions
                )
            }
        }
        #endif

        return Self.buildHeuristicOutcome(from: result, domain: domain, confidence: confidence)
    }

    // MARK: - Internal Helpers

    private func classifyDomain(for text: String) async -> (FlowDomain, CoreMLFlowPrediction) {
        if let prediction = try? await coreMLPredictor.predict(text: text) {
            if let mapped = FlowDomain(rawValue: prediction.label) {
                return (mapped, prediction)
            }
            // If a custom Core ML model returns a custom label, also check case-insensitive match
            if let matched = FlowDomain.allCases.first(where: {
                $0.rawValue.caseInsensitiveCompare(prediction.label) == .orderedSame
            }) {
                return (matched, prediction)
            }
            return (.onboarding, prediction)
        }

        return await OnDeviceFlowDomainClassifier().classifyDomain(for: text)
    }

    private func resolveActiveBackendLabel() -> String {
        if llmProvider != nil {
            return "Custom LLM + Core ML"
        }
        if preferAppleFoundationModels, NotebookFlowFoundationModel.currentAvailability.isAvailable {
            return "Apple Foundation Models + Core ML"
        }
        return "On-Device Core ML + Heuristic Planner"
    }

    private struct ExtractedSignals {
        let intentSummary: String
        let tone: String
        let requiresBranching: Bool
        let allowsOptionalSkip: Bool
        let estimatedScreens: Int
        let context: [String: String]
        let prefilledAnswers: [String: FlowAnswer]
        let customTopics: [String]
        let assumptions: [String]
    }

    private static func extractSignals(from text: String, domain: FlowDomain) -> ExtractedSignals {
        let lowered = text.lowercased()
        var context: [String: String] = [:]
        var prefilled: [String: FlowAnswer] = [:]
        var assumptions: [String] = []

        // Detect explicit user/app name ("named X", "my name is X", "call me X")
        let namePatterns = [
            #"(?:my name is|call me|named|for user|i am)\s+([A-Z][a-zA-Z0-9_-]{1,20})"#,
        ]
        for pattern in namePatterns {
            if let regex = try? NSRegularExpression(pattern: pattern),
               let match = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
               let range = Range(match.range(at: 1), in: text) {
                let extractedName = String(text[range])
                context["name"] = extractedName
                prefilled["name"] = .text(extractedName)
                assumptions.append("Pre-filled participant/project name as '\(extractedName)'.")
                break
            }
        }

        // Detect duration / daily minutes ("15 minutes", "20 min")
        if let regex = try? NSRegularExpression(pattern: #"(\d{1,3})\s*(?:min|mins|minutes|minute)"#, options: .caseInsensitive),
           let match = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
           let range = Range(match.range(at: 1), in: text) {
            let minutes = "\(text[range]) min"
            context["duration"] = minutes
            assumptions.append("Tailored session cadence around \(minutes) per day.")
        }

        // Detect experience level
        if lowered.contains("beginner") || lowered.contains("new to") || lowered.contains("starter") {
            context["level"] = "Beginner"
            prefilled["level"] = .choice("Beginner")
            assumptions.append("Detected beginner experience level; included foundational guidance branch.")
        } else if lowered.contains("intermediate") {
            context["level"] = "Intermediate"
            prefilled["level"] = .choice("Intermediate")
            assumptions.append("Detected intermediate experience level; prioritized practical progression.")
        } else if lowered.contains("advanced") || lowered.contains("expert") {
            context["level"] = "Advanced"
            prefilled["level"] = .choice("Advanced")
            assumptions.append("Detected advanced level; kept setup concise and high-signal.")
        }

        // Detect explicit screen count ("4-step", "5 screens")
        var requestedScreens = 4
        if let regex = try? NSRegularExpression(pattern: #"([2-8])\s*(?:-|\s)?(?:step|steps|screen|screens)"#, options: .caseInsensitive),
           let match = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
           let range = Range(match.range(at: 1), in: text),
           let parsed = Int(text[range]) {
            requestedScreens = parsed
            context["requested_screens"] = String(parsed)
        }

        // Detect branching cues
        let branchingKeywords = ["branch", "conditional", "if ", "depending", "route", "path", "personalized", "beginner", "injury", "low"]
        let requiresBranching = branchingKeywords.contains { lowered.contains($0) } || domain == .learning || domain == .wellness

        // Detect optionality cues
        let allowsOptional = lowered.contains("optional") || lowered.contains("skip")

        // Detect domain/tech topics mentioned by the user
        let candidateTopics: [(needle: String, label: String)] = [
            ("swiftui", "SwiftUI"),
            ("swift", "Swift"),
            ("python", "Python"),
            ("jupyter", "Jupyter Notebooks"),
            ("data science", "Data Science"),
            ("machine learning", "Machine Learning"),
            ("core ml", "Core ML"),
            ("concurrency", "Concurrency"),
            ("meditation", "Meditation"),
            ("breathing", "Breathing"),
            ("sleep", "Sleep Quality"),
            ("strength", "Strength Training"),
            ("cardio", "Cardio"),
            ("mobility", "Mobility & Recovery"),
            ("deep work", "Deep Work"),
            ("pomodoro", "Focus Sprints"),
            ("notifications", "Quiet Notifications"),
        ]
        var detectedTopics: [String] = []
        for item in candidateTopics where lowered.contains(item.needle) {
            if !detectedTopics.contains(item.label) {
                detectedTopics.append(item.label)
            }
        }
        if !detectedTopics.isEmpty {
            context["topics"] = detectedTopics.joined(separator: ", ")
            prefilled["topics"] = .choices(detectedTopics)
        }

        let tone: String = switch domain {
        case .wellness: "calm & encouraging"
        case .quiz, .learning: "motivating & educational"
        case .survey: "neutral & concise"
        case .setupWizard, .productivity: "focused & actionable"
        case .onboarding: "warm & welcoming"
        }

        if requiresBranching {
            assumptions.append("Enabled conditional answer-based routing for personalized follow-up screens.")
        }
        assumptions.append("Selected '\(domain.suggestedThemeName)' theme to match \(domain.displayTitle.lowercased()) UX conventions.")

        let intentSummary = "Create a \(tone) \(domain.displayTitle.lowercased()) flow\(requiresBranching ? " with adaptive branching" : "") tailored to: \"\(text)\""

        return ExtractedSignals(
            intentSummary: intentSummary,
            tone: tone,
            requiresBranching: requiresBranching,
            allowsOptionalSkip: allowsOptional,
            estimatedScreens: max(3, requestedScreens + (requiresBranching ? 1 : 0)),
            context: context,
            prefilledAnswers: prefilled,
            customTopics: detectedTopics,
            assumptions: assumptions
        )
    }

    private static func reconcilePrefilledAnswers(
        _ rawAnswers: [String: FlowAnswer],
        with flow: NotebookFlow
    ) -> [String: FlowAnswer] {
        var reconciled: [String: FlowAnswer] = [:]
        let screensByID = Dictionary(uniqueKeysWithValues: flow.screens.map { ($0.id, $0) })

        for (key, answer) in rawAnswers {
            guard let screen = screensByID[key] else { continue }
            switch (screen.type, answer) {
            case (.input, .text):
                reconciled[key] = answer
            case (.choice, .choice(let val)) where screen.options.contains(val):
                reconciled[key] = answer
            case (.multiChoice, .choices(let vals)):
                let valid = vals.filter { screen.options.contains($0) }
                if !valid.isEmpty {
                    reconciled[key] = .choices(valid)
                }
            default:
                break
            }
        }
        return reconciled
    }

    private static func buildHeuristicFlow(
        for request: String,
        domain: FlowDomain,
        signals: ExtractedSignals
    ) -> NotebookFlow {
        let baseName = "\(domain.displayTitle.replacingOccurrences(of: " ", with: ""))AgentFlow"

        switch domain {
        case .learning:
            let topicOptions = signals.customTopics.count >= 2
                ? signals.customTopics
                : (signals.customTopics + ["SwiftUI", "Python", "Concurrency", "Architecture"]).uniqued()

            return NotebookFlow(
                name: baseName,
                screens: [
                    FlowScreen(
                        id: "welcome",
                        type: .text,
                        title: "Your Personalized Study Plan",
                        subtitle: "Let's tailor your daily learning curriculum based on your background.",
                        next: "level"
                    ),
                    FlowScreen(
                        id: "level",
                        type: .choice,
                        title: "What is your current experience level?",
                        options: ["Beginner", "Intermediate", "Advanced"],
                        next: "topics",
                        routes: ["Beginner": "fundamentals_intro"]
                    ),
                    FlowScreen(
                        id: "fundamentals_intro",
                        type: .text,
                        title: "Step-by-Step Foundations",
                        subtitle: "We'll start with interactive, bite-sized primers before diving deeper.",
                        next: "topics"
                    ),
                    FlowScreen(
                        id: "topics",
                        type: .multiChoice,
                        title: "Which topics do you want to master?",
                        subtitle: "Select all that apply.",
                        options: Array(topicOptions.prefix(5)),
                        next: "cadence"
                    ),
                    FlowScreen(
                        id: "cadence",
                        type: .choice,
                        title: "Preferred daily study commitment",
                        options: ["10 min", "15 min", "20 min", "45 min"],
                        next: "done"
                    ),
                    FlowScreen(
                        id: "done",
                        type: .completion,
                        title: "Curriculum Ready",
                        subtitle: "Your adaptive study path has been configured."
                    ),
                ]
            )

        case .wellness:
            let focusOptions = signals.customTopics.count >= 2
                ? signals.customTopics
                : ["Mindfulness & Calm", "Strength & Mobility", "Better Sleep", "Daily Energy"]

            return NotebookFlow(
                name: baseName,
                screens: [
                    FlowScreen(
                        id: "welcome",
                        type: .text,
                        title: "Welcome to Your Wellness Plan",
                        subtitle: "Answer a few quick questions so we can adapt every session safely.",
                        next: "goal"
                    ),
                    FlowScreen(
                        id: "goal",
                        type: .choice,
                        title: "What is your primary wellness focus?",
                        options: Array(focusOptions.prefix(4)),
                        next: "consideration"
                    ),
                    FlowScreen(
                        id: "consideration",
                        type: .choice,
                        title: "Any physical or schedule considerations?",
                        options: ["No restrictions", "Recovering / gentle pace", "Short on time"],
                        next: "notes",
                        routes: ["Recovering / gentle pace": "gentle_care"]
                    ),
                    FlowScreen(
                        id: "gentle_care",
                        type: .text,
                        title: "Low-Impact Adaptation Enabled",
                        subtitle: "We'll prioritize gentle, recovery-safe sessions with guided warmups.",
                        next: "notes"
                    ),
                    FlowScreen(
                        id: "notes",
                        type: .input,
                        title: "Anything else we should keep in mind?",
                        placeholder: "Optional preference or routine goal",
                        next: "done",
                        required: !signals.allowsOptionalSkip && false
                    ),
                    FlowScreen(
                        id: "done",
                        type: .completion,
                        title: "Your Routine Is Ready",
                        subtitle: "Everything is tuned to your pace."
                    ),
                ]
            )

        case .survey:
            return NotebookFlow(
                name: baseName,
                screens: [
                    FlowScreen(
                        id: "satisfaction",
                        type: .choice,
                        title: "How would you rate your overall experience?",
                        options: ["Very satisfied", "Neutral", "Needs improvement"],
                        next: "highlights",
                        routes: ["Needs improvement": "pain_points"]
                    ),
                    FlowScreen(
                        id: "pain_points",
                        type: .multiChoice,
                        title: "Which areas felt frustrating?",
                        subtitle: "Select all that apply so we can prioritize fixes.",
                        options: ["Onboarding clarity", "Performance", "Missing features", "Documentation"],
                        next: "feedback"
                    ),
                    FlowScreen(
                        id: "highlights",
                        type: .multiChoice,
                        title: "What do you value most so far?",
                        options: ["Ease of use", "Speed", "Design quality", "Flexibility"],
                        next: "feedback"
                    ),
                    FlowScreen(
                        id: "feedback",
                        type: .input,
                        title: "Any additional thoughts? (Optional)",
                        placeholder: "Share one thing we could improve...",
                        next: "done",
                        required: false
                    ),
                    FlowScreen(
                        id: "done",
                        type: .completion,
                        title: "Thank You for Your Feedback",
                        subtitle: "Your responses directly shape upcoming improvements."
                    ),
                ]
            )

        case .quiz:
            return NotebookFlow(
                name: baseName,
                screens: [
                    FlowScreen(
                        id: "intro",
                        type: .text,
                        title: "Quick Knowledge Check",
                        subtitle: "Test your understanding and unlock tailored study recommendations.",
                        next: "q1"
                    ),
                    FlowScreen(
                        id: "q1",
                        type: .choice,
                        title: "Which mechanism guarantees thread-safe UI state updates in Swift?",
                        options: ["@MainActor isolation", "Global mutable state", "Unchecked pointers"],
                        next: "topics"
                    ),
                    FlowScreen(
                        id: "topics",
                        type: .multiChoice,
                        title: "Which concepts would you like to practice next?",
                        options: ["Structured Concurrency", "SwiftUI Navigation", "Core ML Integration", "Unit Testing"],
                        next: "done"
                    ),
                    FlowScreen(
                        id: "done",
                        type: .completion,
                        title: "Assessment Complete",
                        subtitle: "Review your personalized study recommendations next."
                    ),
                ]
            )

        case .setupWizard, .productivity, .onboarding:
            let priorities = signals.customTopics.count >= 2
                ? signals.customTopics
                : ["Deep Focus Blocks", "Smart Reminders", "Weekly Progress Insights", "Minimal Notifications"]

            return NotebookFlow(
                name: baseName,
                screens: [
                    FlowScreen(
                        id: "welcome",
                        type: .text,
                        title: "Let's Set Up Your Workspace",
                        subtitle: "Tailored automatically from your goals in under a minute.",
                        next: "name"
                    ),
                    FlowScreen(
                        id: "name",
                        type: .input,
                        title: "What should we call you or your workspace?",
                        placeholder: "Your name or team",
                        next: "mode"
                    ),
                    FlowScreen(
                        id: "mode",
                        type: .choice,
                        title: "How do you prefer to work?",
                        options: ["Structured deep work", "Flexible daily checklist", "Collaborative team flow"],
                        next: "priorities",
                        routes: ["Structured deep work": "focus_guard"]
                    ),
                    FlowScreen(
                        id: "focus_guard",
                        type: .text,
                        title: "Focus Shield Activated",
                        subtitle: "Non-urgent alerts will stay silent during scheduled deep-work sessions.",
                        next: "priorities"
                    ),
                    FlowScreen(
                        id: "priorities",
                        type: .multiChoice,
                        title: "Choose the features to enable first",
                        options: Array(priorities.prefix(4)),
                        next: "done"
                    ),
                    FlowScreen(
                        id: "done",
                        type: .completion,
                        title: "You're All Set",
                        subtitle: "Your personalized configuration is ready."
                    ),
                ]
            )
        }
    }

    private static func buildHeuristicOutcome(
        from result: FlowResult,
        domain: FlowDomain,
        confidence: Double
    ) -> FlowOutcomeInsight {
        let sortedPairs = result.answers
            .sorted(by: { $0.key < $1.key })
            .map { "\($0.key): \($0.value.description)" }

        let namePrefix: String
        if let name = result.text("name"), !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            namePrefix = "\(name)'s "
        } else {
            namePrefix = "Personalized "
        }

        let primaryChoice = result.answers.values.compactMap(\.stringValue).first
        let multiSelections = result.answers.values.compactMap(\.arrayValue).flatMap { $0 }

        let segment: String = switch domain {
        case .learning:
            result.choice("level").map { "\($0) Learner" } ?? "Active Learner"
        case .wellness:
            result.choice("consideration") == "Recovering / gentle pace" ? "Recovery-Minded Practitioner" : "Consistent Wellness Builder"
        case .survey:
            result.choice("satisfaction") == "Needs improvement" ? "At-Risk Detractor (High Priority)" : "Engaged Promoter"
        case .quiz:
            "Self-Directed Explorer"
        case .setupWizard, .productivity, .onboarding:
            primaryChoice.map { "\($0) Profile" } ?? "Goal-Driven Adopter"
        }

        let summary: String
        if sortedPairs.isEmpty {
            summary = "Completed \(result.flowName) with default settings. Ready to launch with standard \(domain.displayTitle.lowercased()) defaults."
        } else {
            summary = "Inferred '\(segment)' profile across \(result.answers.count) recorded response(s) (\(sortedPairs.joined(separator: " • ")))."
        }

        var actions: [String] = [
            "Persist FlowResult JSON to local storage or user profile state.",
            "Apply '\(domain.suggestedThemeName)' visual preset across follow-up \(domain.displayTitle.lowercased()) screens.",
        ]
        if !multiSelections.isEmpty {
            actions.append("Prioritize modules for: \(multiSelections.prefix(3).joined(separator: ", ")).")
        } else if let primaryChoice {
            actions.append("Tailor home dashboard around '\(primaryChoice)'.")
        }

        return FlowOutcomeInsight(
            headline: "\(namePrefix)\(domain.displayTitle) Blueprint",
            predictedSegment: segment,
            summary: summary,
            confidence: confidence,
            recommendedActions: actions
        )
    }
}

private extension Array where Element: Hashable {
    func uniqued() -> [Element] {
        var seen = Set<Element>()
        return filter { seen.insert($0).inserted }
    }
}
