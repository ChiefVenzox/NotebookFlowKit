import Foundation
import SwiftUI

/// Outcome of calling ``FlowStateManager/advance()``.
public enum FlowNavigationEvent: Equatable, Sendable {
    /// Navigation moved forward to the associated ``FlowScreen``.
    case advanced(to: FlowScreen)

    /// The user finished the flow, producing a ``FlowResult``.
    case completed(FlowResult)

    /// Navigation was prevented because the current screen requires an answer that has not been supplied yet.
    case blocked

    /// Navigation failed due to a structural error in the flow (such as an empty flow or missing next screen).
    case failed(NotebookFlowError)
}

/// Observable state machine that manages screen navigation, back-stack history, progress, and collected answers.
///
/// ``NotebookFlowView`` uses `FlowStateManager` internally, and you can also instantiate `FlowStateManager`
/// directly in unit tests or custom SwiftUI containers to drive navigation programmatically.
///
/// ```swift
/// let manager = FlowStateManager(flow: flow)
/// manager.selectChoice("Fitness", for: "goal")
/// let event = manager.advance()
/// ```
@MainActor
public final class FlowStateManager: ObservableObject {
    /// The active flow definition being navigated.
    public private(set) var flow: NotebookFlow

    /// The screen currently presented to the user, or `nil` if ``flow`` has no screens.
    @Published public private(set) var currentScreen: FlowScreen?

    /// Collected user answers keyed by ``FlowScreen/id``.
    @Published public private(set) var answers: [String: FlowAnswer]

    /// Indicates whether the user has completed the flow.
    @Published public private(set) var isCompleted: Bool

    private var screensByID: [String: FlowScreen]
    private var history: [String]

    /// Creates a state manager starting at the first screen of `flow`.
    ///
    /// - Parameters:
    ///   - flow: The ``NotebookFlow`` to navigate.
    ///   - answers: Optional pre-populated answers keyed by screen ID.
    public init(flow: NotebookFlow, answers: [String: FlowAnswer] = [:]) {
        self.flow = flow
        self.answers = answers
        self.isCompleted = false
        self.currentScreen = flow.screens.first
        self.screensByID = Self.indexScreens(flow.screens)
        self.history = []
    }

    /// `true` when there is at least one previous screen in the navigation history stack.
    public var canGoBack: Bool {
        !history.isEmpty
    }

    /// The 1-based position of ``currentScreen`` within ``NotebookFlow/screens``, or `0` if empty.
    public var currentStepIndex: Int {
        guard let currentScreen, let index = flow.screens.firstIndex(where: { $0.id == currentScreen.id }) else {
            return 0
        }
        return index + 1
    }

    /// Total number of screens defined in ``flow``.
    public var totalScreens: Int {
        flow.screens.count
    }

    /// Fractional progress in the range `0.0...1.0` based on ``currentStepIndex`` and ``totalScreens``.
    public var progressFraction: Double {
        guard totalScreens > 0 else {
            return 0
        }
        return Double(currentStepIndex) / Double(totalScreens)
    }

    /// Ordered list of screen IDs visited along the active path, ending with ``currentScreen`` when present.
    public var visitedScreenIDs: [String] {
        if let currentScreen {
            return history + [currentScreen.id]
        }
        return history
    }

    /// `true` when the current screen satisfies its ``FlowScreen/required`` rule and can move forward.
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

    /// Records freeform text for an `.input` screen.
    public func setText(_ value: String, for screenID: String) {
        answers[screenID] = .text(value)
    }

    /// Selects a single option for a `.choice` screen.
    public func selectChoice(_ option: String, for screenID: String) {
        answers[screenID] = .choice(option)
    }

    /// Toggles selection of an option on a `.multiChoice` screen while preserving selection order.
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

    /// Returns the currently stored ``FlowAnswer`` for `screenID`, if any.
    public func answer(for screenID: String) -> FlowAnswer? {
        answers[screenID]
    }

    /// Resets navigation back to the first screen of ``flow`` and clears history.
    ///
    /// - Parameter answers: Optional initial answers to retain after resetting (empty by default).
    public func reset(answers: [String: FlowAnswer] = [:]) {
        self.answers = answers
        self.history = []
        self.isCompleted = false
        self.currentScreen = flow.screens.first
    }

    /// Replaces the managed flow with `newFlow` and resets navigation to its first screen.
    ///
    /// - Parameters:
    ///   - newFlow: The new ``NotebookFlow`` to load.
    ///   - answers: Optional initial answers for the new flow.
    public func load(_ newFlow: NotebookFlow, answers: [String: FlowAnswer] = [:]) {
        self.flow = newFlow
        self.screensByID = Self.indexScreens(newFlow.screens)
        reset(answers: answers)
    }

    /// Navigates back to the previously visited screen in the user's path, preserving recorded answers.
    ///
    /// - Returns: The restored previous ``FlowScreen``, or `nil` if already at the start.
    @discardableResult
    public func goBack() -> FlowScreen? {
        guard let previousID = history.popLast(), let previous = screensByID[previousID] else {
            return nil
        }

        currentScreen = previous
        isCompleted = false
        return previous
    }

    /// Evaluates routing rules for the current screen and moves forward or completes the flow.
    ///
    /// - Returns: A ``FlowNavigationEvent`` describing the transition, completion, block, or error.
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

    /// Builds a snapshot ``FlowResult`` containing the flow name and all currently collected answers.
    public func completionResult() -> FlowResult {
        FlowResult(flowName: flow.name, answers: answers)
    }

    private static func indexScreens(_ screens: [FlowScreen]) -> [String: FlowScreen] {
        screens.reduce(into: [:]) { map, screen in
            map[screen.id] = map[screen.id] ?? screen
        }
    }
}
