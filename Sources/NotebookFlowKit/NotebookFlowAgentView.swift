import SwiftUI

/// Interactive SwiftUI view that lets users state what they want in natural language,
/// inspects the agent's Core ML + Foundation Models inferences, runs the generated ``NotebookFlow``,
/// and presents actionable post-completion insights.
///
/// ```swift
/// NotebookFlowAgentView { sessionResult in
///     print("Intent:", sessionResult.plan.inference.inferredIntent)
///     print("Segment:", sessionResult.outcome.predictedSegment)
/// }
/// ```
public struct NotebookFlowAgentView: View {
    private enum Phase: Equatable {
        case prompt
        case planning
        case reviewInference(FlowAgentPlan)
        case runningFlow(FlowAgentPlan)
        case completed(FlowAgentSessionResult)
    }

    private let agent: NotebookFlowAgent
    private let suggestionPrompts: [String]
    private let onComplete: (FlowAgentSessionResult) -> Void

    @State private var userInput: String
    @State private var phase: Phase = .prompt
    @State private var errorMessage: String?
    @State private var showsReasoningTrace = false

    /// Default example prompts shown as quick-tap chips on the agent prompt screen.
    public static let defaultSuggestions: [String] = [
        "I want a 15-minute daily SwiftUI & Core ML study plan for an intermediate developer named Deniz.",
        "Create a calm wellness & mobility check-in flow that branches gently if the user is recovering from an injury.",
        "Build a concise customer satisfaction survey that asks follow-up pain points when satisfaction is low.",
    ]

    /// Creates an interactive agent-driven SwiftUI flow view.
    ///
    /// - Parameters:
    ///   - agent: Configured ``NotebookFlowAgent`` instance (`NotebookFlowAgent()` by default).
    ///   - initialPrompt: Optional pre-filled natural-language request.
    ///   - suggestions: Quick-select prompt suggestions displayed below the input box.
    ///   - onComplete: Callback invoked with ``FlowAgentSessionResult`` when the user completes the generated flow.
    public init(
        agent: NotebookFlowAgent = NotebookFlowAgent(),
        initialPrompt: String = "",
        suggestions: [String] = NotebookFlowAgentView.defaultSuggestions,
        onComplete: @escaping (FlowAgentSessionResult) -> Void = { _ in }
    ) {
        self.agent = agent
        self.suggestionPrompts = suggestions
        self.onComplete = onComplete
        _userInput = State(initialValue: initialPrompt)
    }

    public var body: some View {
        Group {
            switch phase {
            case .prompt:
                promptScreen
            case .planning:
                planningScreen
            case .reviewInference(let plan):
                inferenceReviewScreen(for: plan)
            case .runningFlow(let plan):
                NotebookFlowView(
                    flow: plan.flow,
                    initialAnswers: plan.inference.extractedAnswers,
                    theme: plan.inference.recommendedTheme
                ) { flowResult in
                    Task {
                        let insight = await agent.inferOutcome(from: flowResult, plan: plan)
                        let sessionResult = FlowAgentSessionResult(
                            plan: plan,
                            flowResult: flowResult,
                            outcome: insight
                        )
                        phase = .completed(sessionResult)
                        onComplete(sessionResult)
                    }
                }
            case .completed(let sessionResult):
                outcomeScreen(for: sessionResult)
            }
        }
    }

    // MARK: - Phase Screens

    private var promptScreen: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 8) {
                    runtimeStatusBadge

                    Text("Tell the Flow Agent what you need")
                        .font(.largeTitle.weight(.semibold))
                        .fixedSize(horizontal: false, vertical: true)

                    Text("Describe your goal, audience, or personal preferences. The agent infers domain & intent with Core ML, synthesizes a tailored flow, and deduces insights from your answers.")
                        .font(.body)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                TextField(
                    "e.g. Build a 4-step focus routine wizard for deep work...",
                    text: $userInput,
                    axis: .vertical
                )
                .lineLimit(3...6)
                .textFieldStyle(.roundedBorder)

                if let errorMessage {
                    Label(errorMessage, systemImage: "exclamationmark.triangle.fill")
                        .font(.callout)
                        .foregroundStyle(.red)
                }

                Button {
                    startPlanning()
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "sparkles")
                        Text("Infer Intent & Build Flow")
                    }
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .disabled(userInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)

                if !suggestionPrompts.isEmpty {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Try an example")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)

                        ForEach(suggestionPrompts, id: \.self) { suggestion in
                            Button {
                                userInput = suggestion
                            } label: {
                                HStack(alignment: .top, spacing: 10) {
                                    Image(systemName: "text.bubble")
                                        .foregroundStyle(.tint)
                                    Text(suggestion)
                                        .font(.subheadline)
                                        .multilineTextAlignment(.leading)
                                        .foregroundStyle(.primary)
                                    Spacer()
                                }
                                .padding(12)
                                .background(Color.secondary.opacity(0.08))
                                .clipShape(RoundedRectangle(cornerRadius: 10))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.top, 4)
                }
            }
            .padding(24)
            .frame(maxWidth: 620, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
    }

    private var planningScreen: some View {
        VStack(spacing: 14) {
            ProgressView()
                .controlSize(.large)
            Text("Classifying intent & synthesizing personalized flow…")
                .font(.headline)
            Text("Running Core ML domain inference, consulting tools, and validating screen graph.")
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(32)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func inferenceReviewScreen(for plan: FlowAgentPlan) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                HStack {
                    Label(plan.inference.activeBackend, systemImage: "cpu")
                        .font(.caption.weight(.semibold))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Color.accentColor.opacity(0.12))
                        .clipShape(Capsule())

                    Spacer()

                    Button("Edit Prompt") {
                        phase = .prompt
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                }

                Text("Agent Inference Summary")
                    .font(.title.weight(.semibold))

                Text(plan.inference.inferredIntent)
                    .font(.body)
                    .foregroundStyle(.secondary)

                HStack(spacing: 12) {
                    metricPill(
                        title: "Core ML Domain",
                        value: "\(plan.inference.domain.displayTitle) (\(Int((plan.inference.domainConfidence * 100).rounded()))%)"
                    )
                    metricPill(
                        title: "Screens",
                        value: "\(plan.flow.screens.count)\(plan.inference.requiresBranching ? " • Branching" : "")"
                    )
                    metricPill(
                        title: "Theme",
                        value: plan.inference.recommendedThemeName.capitalized
                    )
                }

                if !plan.inference.extractedContext.isEmpty {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Extracted Signals")
                            .font(.subheadline.weight(.semibold))
                        ForEach(plan.inference.extractedContext.keys.sorted(), id: \.self) { key in
                            if let val = plan.inference.extractedContext[key] {
                                Text("• \(key): \(val)")
                                    .font(.caption.monospaced())
                            }
                        }
                    }
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.secondary.opacity(0.08))
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text("Key Deductions")
                        .font(.subheadline.weight(.semibold))
                    ForEach(plan.inference.keyAssumptions, id: \.self) { item in
                        Label(item, systemImage: "checkmark.circle.fill")
                            .font(.subheadline)
                    }
                }

                DisclosureGroup("Reasoning Trace (\(plan.reasoningTrace.count) steps)", isExpanded: $showsReasoningTrace) {
                    VStack(alignment: .leading, spacing: 10) {
                        ForEach(plan.reasoningTrace) { step in
                            VStack(alignment: .leading, spacing: 2) {
                                Text(step.title)
                                    .font(.caption.weight(.semibold))
                                Text(step.detail)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                    .padding(.top, 8)
                }
                .font(.subheadline.weight(.medium))

                Button {
                    phase = .runningFlow(plan)
                } label: {
                    HStack(spacing: 8) {
                        Text("Start Personalized Flow")
                        Image(systemName: "arrow.right")
                    }
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .tint(plan.inference.recommendedTheme.accentColor)
                .padding(.top, 6)
            }
            .padding(24)
            .frame(maxWidth: 620, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
    }

    private func outcomeScreen(for sessionResult: FlowAgentSessionResult) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Label("Outcome Inference Complete", systemImage: "sparkles")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.tint)

                Text(sessionResult.outcome.headline)
                    .font(.largeTitle.weight(.semibold))

                HStack(spacing: 12) {
                    metricPill(title: "Inferred Segment", value: sessionResult.outcome.predictedSegment)
                    metricPill(title: "Confidence", value: "\(Int((sessionResult.outcome.confidence * 100).rounded()))%")
                }

                Text(sessionResult.outcome.summary)
                    .font(.body)
                    .foregroundStyle(.secondary)

                VStack(alignment: .leading, spacing: 8) {
                    Text("Recommended Next Actions")
                        .font(.headline)
                    ForEach(sessionResult.outcome.recommendedActions, id: \.self) { action in
                        Label(action, systemImage: "arrow.turn.down.right")
                            .font(.subheadline)
                    }
                }
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.secondary.opacity(0.08))
                .clipShape(RoundedRectangle(cornerRadius: 12))

                HStack(spacing: 12) {
                    Button("Replay Flow") {
                        phase = .runningFlow(sessionResult.plan)
                    }
                    .buttonStyle(.bordered)

                    Button {
                        phase = .prompt
                    } label: {
                        Text("New Agent Request")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                }
                .padding(.top, 4)
            }
            .padding(24)
            .frame(maxWidth: 620, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
    }

    private var runtimeStatusBadge: some View {
        let availability = NotebookFlowFoundationModel.currentAvailability
        let label = availability.isAvailable
            ? "Apple Foundation Models + Core ML Active"
            : "On-Device Core ML + Agent Planner Ready"
        return Label(label, systemImage: availability.isAvailable ? "apple.intelligence" : "brain.head.profile")
            .font(.caption.weight(.medium))
            .foregroundStyle(.secondary)
    }

    private func metricPill(title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.caption2)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.caption.weight(.semibold))
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(Color.secondary.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }

    private func startPlanning() {
        errorMessage = nil
        let prompt = userInput
        phase = .planning

        Task {
            do {
                let plan = try await agent.planFlow(for: prompt)
                phase = .reviewInference(plan)
            } catch {
                errorMessage = error.localizedDescription
                phase = .prompt
            }
        }
    }
}

#Preview("NotebookFlowAgentView") {
    NotebookFlowAgentView()
}
