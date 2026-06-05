import SwiftUI

public struct NotebookFlowView: View {
    @StateObject private var manager: FlowStateManager

    private let theme: NotebookFlowTheme
    private let showsProgress: Bool
    private let loadError: Error?
    private let onComplete: (FlowResult) -> Void

    public init(
        fileName: String,
        bundle: Bundle = .main,
        theme: NotebookFlowTheme = .basic,
        showsProgress: Bool = true,
        onComplete: @escaping (FlowResult) -> Void
    ) {
        let loadResult = Result {
            try NotebookFlowLoader().load(named: fileName, bundle: bundle)
        }

        switch loadResult {
        case .success(let flow):
            _manager = StateObject(wrappedValue: FlowStateManager(flow: flow))
            loadError = nil
        case .failure(let error):
            _manager = StateObject(wrappedValue: FlowStateManager(flow: NotebookFlow(name: fileName, screens: [])))
            loadError = error
        }

        self.theme = theme
        self.showsProgress = showsProgress
        self.onComplete = onComplete
    }

    public init(
        flow: NotebookFlow,
        theme: NotebookFlowTheme = .basic,
        showsProgress: Bool = true,
        onComplete: @escaping (FlowResult) -> Void
    ) {
        _manager = StateObject(wrappedValue: FlowStateManager(flow: flow))
        self.theme = theme
        self.showsProgress = showsProgress
        self.loadError = nil
        self.onComplete = onComplete
    }

    public var body: some View {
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

            Spacer(minLength: 24)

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

            Spacer(minLength: 24)

            footer(for: screen)
        }
        .padding(24)
        .frame(maxWidth: 560, maxHeight: .infinity, alignment: .leading)
        .frame(maxWidth: .infinity)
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
