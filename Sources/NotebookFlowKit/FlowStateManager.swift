import Foundation
import SwiftUI

public enum FlowNavigationEvent: Equatable, Sendable {
    case advanced(to: FlowScreen)
    case completed(FlowResult)
    case blocked
    case failed(NotebookFlowError)
}

@MainActor
public final class FlowStateManager: ObservableObject {
    public let flow: NotebookFlow

    @Published public private(set) var currentScreen: FlowScreen?
    @Published public private(set) var answers: [String: FlowAnswer]
    @Published public private(set) var isCompleted: Bool

    private let screensByID: [String: FlowScreen]
    private var history: [String]

    public init(flow: NotebookFlow, answers: [String: FlowAnswer] = [:]) {
        self.flow = flow
        self.answers = answers
        self.isCompleted = false
        self.currentScreen = flow.screens.first
        self.screensByID = flow.screens.reduce(into: [:]) { screensByID, screen in
            screensByID[screen.id] = screensByID[screen.id] ?? screen
        }
        self.history = []
    }

    public var canGoBack: Bool {
        !history.isEmpty
    }

    public var currentStepIndex: Int {
        guard let currentScreen, let index = flow.screens.firstIndex(where: { $0.id == currentScreen.id }) else {
            return 0
        }
        return index + 1
    }

    public var totalScreens: Int {
        flow.screens.count
    }

    public var progressFraction: Double {
        guard totalScreens > 0 else {
            return 0
        }
        return Double(currentStepIndex) / Double(totalScreens)
    }

    public var canAdvance: Bool {
        guard let currentScreen else {
            return false
        }

        switch currentScreen.type {
        case .text, .completion:
            return true
        case .choice:
            guard currentScreen.required else {
                return true
            }

            if case .choice? = answers[currentScreen.id] {
                return true
            }
            return false
        case .multiChoice:
            guard currentScreen.required else {
                return true
            }

            if case .choices(let values)? = answers[currentScreen.id] {
                return !values.isEmpty
            }
            return false
        case .input:
            guard currentScreen.required else {
                return true
            }

            if case .text(let value)? = answers[currentScreen.id] {
                return !value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            }
            return false
        }
    }

    public func setText(_ value: String, for screenID: String) {
        answers[screenID] = .text(value)
    }

    public func selectChoice(_ option: String, for screenID: String) {
        answers[screenID] = .choice(option)
    }

    public func toggleChoice(_ option: String, for screenID: String) {
        let currentValues: [String]
        if case .choices(let values)? = answers[screenID] {
            currentValues = values
        } else {
            currentValues = []
        }

        if currentValues.contains(option) {
            answers[screenID] = .choices(currentValues.filter { $0 != option })
        } else {
            answers[screenID] = .choices(currentValues + [option])
        }
    }

    public func answer(for screenID: String) -> FlowAnswer? {
        answers[screenID]
    }

    @discardableResult
    public func goBack() -> FlowScreen? {
        guard let previousID = history.popLast(), let previous = screensByID[previousID] else {
            return nil
        }

        currentScreen = previous
        isCompleted = false
        return previous
    }

    @discardableResult
    public func advance() -> FlowNavigationEvent {
        guard let screen = currentScreen else {
            return .failed(.emptyFlow)
        }

        if screen.type == .completion {
            let result = completionResult()
            isCompleted = true
            return .completed(result)
        }

        guard canAdvance else {
            return .blocked
        }

        guard let nextID = screen.nextScreenID(for: answers[screen.id]) else {
            let result = completionResult()
            isCompleted = true
            return .completed(result)
        }

        guard let nextScreen = screensByID[nextID] else {
            return .failed(.missingNextScreen(from: screen.id, next: nextID))
        }

        history.append(screen.id)
        currentScreen = nextScreen
        return .advanced(to: nextScreen)
    }

    public func completionResult() -> FlowResult {
        FlowResult(flowName: flow.name, answers: answers)
    }
}
