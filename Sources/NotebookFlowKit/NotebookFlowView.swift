import SwiftUI

/// Native SwiftUI container that renders a ``NotebookFlow`` screen by screen, manages progress and back navigation,
/// and delivers a ``FlowResult`` when the user finishes.
///
/// Load a bundled JSON flow by name:
/// ```swift
/// NotebookFlowView(fileName: "starter_flow") { result in
///     print(result.answers)
/// }
/// ```
///
/// Or pass an in-memory ``NotebookFlow`` (including flows created with ``NotebookFlowAIGenerator``):
/// ```swift
/// NotebookFlowView(flow: generatedFlow, theme: .ocean) { result in
///     print(result.choice("goal") ?? "No goal")
/// }
/// ```
public struct NotebookFlowView: View {
    @StateObject private var manager: FlowStateManager

    private let sourceFlow: NotebookFlow
    private let initialAnswers: [String: FlowAnswer]
    private let theme: NotebookFlowTheme
    private let showsProgress: Bool
    private let loadError: Error?
    private let onComplete: (FlowResult) -> Void

    /// Creates a SwiftUI flow view by loading a JSON file from `bundle`.
    ///
    /// - Parameters:
    ///   - fileName: JSON resource name, with or without `.json` (for example, `"starter_flow"`).
    ///   - bundle: Bundle containing the JSON file (`.main` by default).
    ///   - initialAnswers: Optional pre-populated answers keyed by screen ID.
    ///   - theme: Visual styling configuration (`.basic` by default).
    ///   - showsProgress: Whether to show the step progress bar at the top of the flow.
    ///   - onComplete: Closure invoked with a ``FlowResult`` when the user finishes the flow.
    public init(
        fileName: String,
        bundle: Bundle = .main,
        initialAnswers: [String: FlowAnswer] = [:],
        theme: NotebookFlowTheme = .basic,
        showsProgress: Bool = true,
        onComplete: @escaping (FlowResult) -> Void
    ) {
        let loadResult = Result {
            try NotebookFlowLoader().load(named: fileName, bundle: bundle)
        }

        switch loadResult {
        case .success(let flow):
            _manager = StateObject(wrappedValue: FlowStateManager(flow: flow, answers: initialAnswers))
            sourceFlow = flow
            loadError = nil
        case .failure(let error):
            let fallback = NotebookFlow(name: fileName, screens: [])
            _manager = StateObject(wrappedValue: FlowStateManager(flow: fallback))
            sourceFlow = fallback
            loadError = error
        }

        self.initialAnswers = initialAnswers
        self.theme = theme
        self.showsProgress = showsProgress
        self.onComplete = onComplete
    }

    /// Creates a SwiftUI flow view from an in-memory ``NotebookFlow``.
    ///
    /// If the parent view later passes a different `flow` value, `NotebookFlowView` automatically
    /// loads the new flow and resets navigation to its first screen.
    ///
    /// - Parameters:
    ///   - flow: Validated ``NotebookFlow`` value to present.
    ///   - initialAnswers: Optional pre-populated answers keyed by screen ID (for example, answers inferred by ``NotebookFlowAgent``).
    ///   - theme: Visual styling configuration (`.basic` by default).
    ///   - showsProgress: Whether to show the step progress bar at the top of the flow.
    ///   - onComplete: Closure invoked with a ``FlowResult`` when the user finishes the flow.
    public init(
        flow: NotebookFlow,
        initialAnswers: [String: FlowAnswer] = [:],
        theme: NotebookFlowTheme = .basic,
        showsProgress: Bool = true,
        onComplete: @escaping (FlowResult) -> Void
    ) {
        _manager = StateObject(wrappedValue: FlowStateManager(flow: flow, answers: initialAnswers))
        self.sourceFlow = flow
        self.initialAnswers = initialAnswers
        self.theme = theme
        self.showsProgress = showsProgress
        self.loadError = nil
        self.onComplete = onComplete
    }

    public var body: some View {
        let stateManager = manager
        let seededAnswers = initialAnswers
        if #available(iOS 17.0, macOS 14.0, *) {
            mainContent.onChange(of: sourceFlow) { _, updatedFlow in
                Task { @MainActor in
                    stateManager.load(updatedFlow, answers: seededAnswers)
                }
            }
        } else {
            mainContent.onChange(of: sourceFlow) { updatedFlow in
                Task { @MainActor in
                    stateManager.load(updatedFlow, answers: seededAnswers)
                }
            }
        }
    }

    private var mainContent: some View {
        Group {
            if let loadError {
                errorView(loadError)
            } else if let screen = manager.currentScreen {
                flowContent(for: screen)
            } else {
                errorView(NotebookFlowError.emptyFlow)
            }
        }
        .background(theme.backgroundColor)
    }

    @ViewBuilder
    private func flowContent(for screen: FlowScreen) -> some View {
        VStack(alignment: .leading, spacing: theme.spacing) {
            if showsProgress {
                progressHeader
            }

            ViewThatFits(in: .vertical) {
                VStack(alignment: .leading, spacing: theme.spacing) {
                    Spacer(minLength: 24)
                    screenBody(for: screen)
                    Spacer(minLength: 24)
                }

                ScrollView {
                    VStack(alignment: .leading, spacing: theme.spacing) {
                        screenBody(for: screen)
                    }
                    .padding(.vertical, 12)
                }
            }

            footer(for: screen)
        }
        .padding(24)
        .frame(maxWidth: 560, maxHeight: .infinity, alignment: .leading)
        .frame(maxWidth: .infinity)
    }

    @ViewBuilder
    private func screenBody(for screen: FlowScreen) -> some View {
        header(for: screen)

        switch screen.type {
        case .text, .completion:
            EmptyView()
        case .choice:
            choiceList(for: screen)
        case .multiChoice:
            multiChoiceList(for: screen)
        case .input:
            textInput(for: screen)
        }
    }

    private var progressHeader: some View {
        VStack(alignment: .leading, spacing: 8) {
            ProgressView(value: manager.progressFraction)
                .tint(theme.accentColor)

            Text("\(manager.currentStepIndex) of \(manager.totalScreens)")
                .font(.caption)
                .foregroundStyle(theme.secondaryForegroundColor)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Flow progress")
        .accessibilityValue("\(manager.currentStepIndex) of \(manager.totalScreens)")
    }

    private func header(for screen: FlowScreen) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(screen.title)
                .font(.largeTitle.weight(.semibold))
                .foregroundStyle(theme.foregroundColor)
                .fixedSize(horizontal: false, vertical: true)

            if let subtitle = screen.subtitle, !subtitle.isEmpty {
                Text(subtitle)
                    .font(.body)
                    .foregroundStyle(theme.secondaryForegroundColor)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func choiceList(for screen: FlowScreen) -> some View {
        VStack(spacing: 10) {
            ForEach(screen.options, id: \.self) { option in
                optionButton(
                    title: option,
                    isSelected: isSingleChoiceSelected(option, in: screen),
                    systemImage: isSingleChoiceSelected(option, in: screen) ? "checkmark.circle.fill" : "circle"
                ) {
                    manager.selectChoice(option, for: screen.id)
                }
            }
        }
        .padding(.top, 8)
    }

    private func multiChoiceList(for screen: FlowScreen) -> some View {
        VStack(spacing: 10) {
            ForEach(screen.options, id: \.self) { option in
                optionButton(
                    title: option,
                    isSelected: isMultiChoiceSelected(option, in: screen),
                    systemImage: isMultiChoiceSelected(option, in: screen) ? "checkmark.square.fill" : "square"
                ) {
                    manager.toggleChoice(option, for: screen.id)
                }
            }
        }
        .padding(.top, 8)
    }

    private func textInput(for screen: FlowScreen) -> some View {
        TextField(screen.placeholder ?? "Enter text", text: textBinding(for: screen))
            .textFieldStyle(.roundedBorder)
            .font(.body)
            .padding(.top, 8)
            .submitLabel(.continue)
            .onSubmit {
                if manager.canAdvance {
                    handleAdvance()
                }
            }
    }

    private func footer(for screen: FlowScreen) -> some View {
        HStack(spacing: 12) {
            if manager.canGoBack {
                Button {
                    manager.goBack()
                } label: {
                    Image(systemName: "chevron.left")
                        .frame(width: 20, height: 20)
                }
                .buttonStyle(.bordered)
                .accessibilityLabel("Back")
            }

            Button {
                handleAdvance()
            } label: {
                HStack(spacing: 8) {
                    Text(primaryActionTitle(for: screen))
                    Image(systemName: screen.type == .completion ? "checkmark" : "arrow.right")
                }
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .tint(theme.accentColor)
            .disabled(!manager.canAdvance)
            .accessibilityLabel(primaryActionTitle(for: screen))
        }
    }

    private func optionButton(
        title: String,
        isSelected: Bool,
        systemImage: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Text(title)
                    .font(.body.weight(.medium))
                    .foregroundStyle(isSelected ? theme.selectedOptionForegroundColor : theme.foregroundColor)
                    .multilineTextAlignment(.leading)

                Spacer()

                Image(systemName: systemImage)
                    .foregroundStyle(isSelected ? theme.accentColor : theme.secondaryForegroundColor)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 13)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(isSelected ? theme.selectedOptionBackgroundColor : theme.optionBackgroundColor)
            .clipShape(RoundedRectangle(cornerRadius: theme.cornerRadius))
            .overlay {
                RoundedRectangle(cornerRadius: theme.cornerRadius)
                    .stroke(isSelected ? theme.accentColor : theme.optionBorderColor, lineWidth: 1)
            }
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private func errorView(_ error: Error) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Unable to load flow")
                .font(.title2.weight(.semibold))
                .foregroundStyle(theme.foregroundColor)

            Text(error.localizedDescription)
                .font(.body)
                .foregroundStyle(theme.secondaryForegroundColor)
        }
        .padding(24)
        .frame(maxWidth: 560, maxHeight: .infinity, alignment: .center)
        .frame(maxWidth: .infinity)
        .background(theme.backgroundColor)
    }

    private func handleAdvance() {
        let event = manager.advance()
        if case .completed(let result) = event {
            onComplete(result)
        }
    }

    private func primaryActionTitle(for screen: FlowScreen) -> String {
        switch screen.type {
        case .completion:
            "Done"
        default:
            "Continue"
        }
    }

    private func textBinding(for screen: FlowScreen) -> Binding<String> {
        Binding(
            get: {
                if case .text(let value)? = manager.answer(for: screen.id) {
                    return value
                }
                return ""
            },
            set: { value in
                manager.setText(value, for: screen.id)
            }
        )
    }

    private func isSingleChoiceSelected(_ option: String, in screen: FlowScreen) -> Bool {
        if case .choice(let value)? = manager.answer(for: screen.id) {
            return value == option
        }
        return false
    }

    private func isMultiChoiceSelected(_ option: String, in screen: FlowScreen) -> Bool {
        if case .choices(let values)? = manager.answer(for: screen.id) {
            return values.contains(option)
        }
        return false
    }
}

// MARK: - Xcode Canvas Previews

#Preview("Starter Onboarding Flow") {
    NotebookFlowView(
        flow: NotebookFlow(
            name: "StarterFlow",
            screens: [
                FlowScreen(
                    id: "welcome",
                    type: .text,
                    title: "Welcome to NotebookFlowKit",
                    subtitle: "Design onboarding, surveys, and setup wizards in JSON or Python.",
                    next: "goal"
                ),
                FlowScreen(
                    id: "goal",
                    type: .choice,
                    title: "What are you building today?",
                    subtitle: "Choose one to personalize your setup.",
                    options: ["App Onboarding", "User Survey", "Interactive Quiz"],
                    next: "name"
                ),
                FlowScreen(
                    id: "name",
                    type: .input,
                    title: "What should we call your project?",
                    placeholder: "MyAwesomeApp",
                    next: "done"
                ),
                FlowScreen(
                    id: "done",
                    type: .completion,
                    title: "You're ready to ship",
                    subtitle: "Your SwiftUI flow is configured."
                ),
            ]
        )
    ) { _ in }
}

#Preview("Conditional Branching Flow") {
    NotebookFlowView(
        flow: NotebookFlow(
            name: "ConditionalFlow",
            screens: [
                FlowScreen(
                    id: "goal",
                    type: .choice,
                    title: "Choose your learning path",
                    options: ["SwiftUI", "Python & Jupyter"],
                    next: "swiftui_setup",
                    routes: ["Python & Jupyter": "python_setup"]
                ),
                FlowScreen(
                    id: "swiftui_setup",
                    type: .text,
                    title: "SwiftUI Track",
                    subtitle: "Drop NotebookFlowView into any sheet, tab, or NavigationStack.",
                    next: "done"
                ),
                FlowScreen(
                    id: "python_setup",
                    type: .text,
                    title: "Python & Jupyter Track",
                    subtitle: "Author flows in notebooks and export validated JSON.",
                    next: "done"
                ),
                FlowScreen(
                    id: "done",
                    type: .completion,
                    title: "Path selected"
                ),
            ]
        ),
        theme: .forest
    ) { _ in }
}

#Preview("Multi-Choice & Ocean Theme") {
    NotebookFlowView(
        flow: NotebookFlow(
            name: "SurveyFlow",
            screens: [
                FlowScreen(
                    id: "topics",
                    type: .multiChoice,
                    title: "Which features matter most?",
                    subtitle: "Select all that apply.",
                    options: [
                        "Zero external dependencies",
                        "Conditional JSON routing",
                        "Custom SwiftUI themes",
                        "AI-generated flows",
                    ],
                    next: "done"
                ),
                FlowScreen(
                    id: "done",
                    type: .completion,
                    title: "Thanks for sharing!"
                ),
            ]
        ),
        theme: .ocean
    ) { _ in }
}

#Preview("Missing File Error State") {
    NotebookFlowView(fileName: "nonexistent_flow") { _ in }
}
