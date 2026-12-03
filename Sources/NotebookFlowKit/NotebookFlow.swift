import Foundation

/// A complete, self-contained multi-screen flow definition that can be loaded from JSON
/// or constructed directly in Swift.
///
/// A `NotebookFlow` represents an ordered graph of ``FlowScreen`` steps—such as an onboarding
/// sequence, survey, quiz, or setup wizard—rendered natively in SwiftUI by ``NotebookFlowView``.
///
/// ```swift
/// let flow = NotebookFlow(
///     name: "StarterFlow",
///     screens: [
///         FlowScreen(id: "welcome", type: .text, title: "Welcome", next: "goal"),
///         FlowScreen(id: "goal", type: .choice, title: "Pick a focus", options: ["SwiftUI", "Python"], next: "done"),
///         FlowScreen(id: "done", type: .completion, title: "All set!")
///     ]
/// )
/// ```
public struct NotebookFlow: Codable, Equatable, Sendable {
    /// A human-readable identifier for the flow, echoed back in ``FlowResult/flowName``.
    public let name: String

    /// The ordered collection of screens belonging to this flow.
    ///
    /// Navigation begins at `screens.first` and follows each screen's ``FlowScreen/next``
    /// or conditional ``FlowScreen/routes`` rules until reaching a ``FlowScreenType/completion`` screen
    /// or a screen with no next destination.
    public let screens: [FlowScreen]

    /// Creates a new flow definition in memory.
    ///
    /// - Parameters:
    ///   - name: The name of the flow.
    ///   - screens: The ordered list of ``FlowScreen`` steps. Must contain at least one screen to pass ``validate()``.
    public init(name: String, screens: [FlowScreen]) {
        self.name = name
        self.screens = screens
    }
}

/// A single step within a ``NotebookFlow``.
///
/// Each screen has a unique ``id``, a presentation ``type``, primary ``title`` copy,
/// optional configuration (such as ``subtitle``, ``options``, or ``placeholder``),
/// and routing rules via ``next`` and ``routes``.
public struct FlowScreen: Codable, Equatable, Identifiable, Sendable {
    /// Unique identifier for this screen within the flow, also used as the key in ``FlowResult/answers``.
    public let id: String

    /// Controls how the screen is rendered and what input it collects.
    public let type: FlowScreenType

    /// Primary headline displayed on the screen.
    public let title: String

    /// Optional supporting text displayed beneath ``title``.
    public let subtitle: String?

    /// Selectable option labels for ``FlowScreenType/choice`` and ``FlowScreenType/multiChoice`` screens.
    public let options: [String]

    /// Optional placeholder string shown inside ``FlowScreenType/input`` text fields.
    public let placeholder: String?

    /// Default next screen identifier when advancing linearly, or the `"default"` fallback when ``routes`` are used.
    public let next: String?

    /// Conditional answer-to-screen routing table mapping an answer value to a target screen ``id``.
    ///
    /// In JSON, conditional routing is authored by passing an object to `"next"`:
    /// ```json
    /// "next": {
    ///   "Fitness": "fitness_setup",
    ///   "default": "general_setup"
    /// }
    /// ```
    public let routes: [String: String]

    /// Whether the user must provide a non-empty answer before advancing from this screen.
    ///
    /// Defaults to `true` for `.choice`, `.multiChoice`, and `.input` screens, and `false` for `.text` and `.completion`.
    public let required: Bool

    /// Creates a single flow screen.
    ///
    /// - Parameters:
    ///   - id: Unique identifier for the screen within the flow.
    ///   - type: The screen presentation and input type.
    ///   - title: Main headline text.
    ///   - subtitle: Optional secondary description text.
    ///   - options: Choice labels (required for `.choice` and `.multiChoice`).
    ///   - placeholder: Optional placeholder text for `.input` screens.
    ///   - next: Default next screen ID or fallback target when no conditional route matches.
    ///   - routes: Optional dictionary mapping specific answer values to target screen IDs.
    ///   - required: Overrides whether an answer is required before advancing. When `nil`, uses the default for `type`.
    public init(
        id: String,
        type: FlowScreenType,
        title: String,
        subtitle: String? = nil,
        options: [String] = [],
        placeholder: String? = nil,
        next: String? = nil,
        routes: [String: String] = [:],
        required: Bool? = nil
    ) {
        self.id = id
        self.type = type
        self.title = title
        self.subtitle = subtitle
        self.options = options
        self.placeholder = placeholder
        self.next = next
        self.routes = routes
        self.required = required ?? type.defaultRequired
    }

    enum CodingKeys: String, CodingKey {
        case id
        case type
        case title
        case subtitle
        case options
        case placeholder
        case next
        case required
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let type = try container.decode(FlowScreenType.self, forKey: .type)

        id = try container.decode(String.self, forKey: .id)
        self.type = type
        title = try container.decode(String.self, forKey: .title)
        subtitle = try container.decodeIfPresent(String.self, forKey: .subtitle)
        options = try container.decodeIfPresent([String].self, forKey: .options) ?? []
        placeholder = try container.decodeIfPresent(String.self, forKey: .placeholder)
        if let routeMap = try? container.decodeIfPresent([String: String].self, forKey: .next) {
            routes = routeMap.filter { $0.key != "default" }
            next = routeMap["default"]
        } else {
            next = try container.decodeIfPresent(String.self, forKey: .next)
            routes = [:]
        }
        required = try container.decodeIfPresent(Bool.self, forKey: .required) ?? type.defaultRequired
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(type, forKey: .type)
        try container.encode(title, forKey: .title)
        try container.encodeIfPresent(subtitle, forKey: .subtitle)
        if !options.isEmpty {
            try container.encode(options, forKey: .options)
        }
        try container.encodeIfPresent(placeholder, forKey: .placeholder)
        if routes.isEmpty {
            try container.encodeIfPresent(next, forKey: .next)
        } else {
            var routeMap = routes
            if let next {
                routeMap["default"] = next
            }
            try container.encode(routeMap, forKey: .next)
        }
        if required != type.defaultRequired {
            try container.encode(required, forKey: .required)
        }
    }

    /// Resolves the target screen identifier to visit next given the user's answer on this screen.
    ///
    /// - Parameter answer: The current ``FlowAnswer`` recorded for this screen, if any.
    /// - Returns: The matching conditional route target from ``routes``, or ``next`` as fallback, or `nil` if terminal.
    public func nextScreenID(for answer: FlowAnswer?) -> String? {
        guard !routes.isEmpty else {
            return next
        }

        switch answer {
        case .choice(let value):
            return routes[value] ?? next
        case .choices(let values):
            return values.compactMap { routes[$0] }.first ?? next
        case .text(let value):
            return routes[value] ?? next
        case nil:
            return next
        }
    }
}

/// Supported visual and interactive screen types in a ``NotebookFlow``.
///
/// When decoding JSON, common snake_case and shorthand aliases (such as `"single_choice"`,
/// `"multi_choice"`, `"text_input"`, and `"done"`) are automatically normalized.
public enum FlowScreenType: String, Codable, Equatable, CaseIterable, Sendable {
    /// Informational message screen with title, optional subtitle, and a continue button.
    case text

    /// Single-selection list of options.
    case choice

    /// Multi-selection checklist of options.
    case multiChoice

    /// Freeform single-line text input screen.
    case input

    /// Final summary/completion screen whose primary button finishes the flow.
    case completion

    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let rawValue = try container.decode(String.self)
        let normalized = rawValue
            .replacingOccurrences(of: "-", with: "_")
            .lowercased()

        switch normalized {
        case "text":
            self = .text
        case "choice", "single_choice", "singlechoice":
            self = .choice
        case "multi_choice", "multichoice", "multi":
            self = .multiChoice
        case "input", "text_input", "textinput":
            self = .input
        case "completion", "done":
            self = .completion
        default:
            throw DecodingError.dataCorruptedError(
                in: container,
                debugDescription: "Unsupported flow screen type: \(rawValue)"
            )
        }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(rawValue)
    }

    var defaultRequired: Bool {
        switch self {
        case .choice, .multiChoice, .input:
            true
        case .text, .completion:
            false
        }
    }
}

/// A strongly-typed user response recorded for an interactive ``FlowScreen``.
public enum FlowAnswer: Codable, Equatable, Sendable, CustomStringConvertible {
    /// Freeform text entered on an ``FlowScreenType/input`` screen.
    case text(String)

    /// Single option selected on a ``FlowScreenType/choice`` screen.
    case choice(String)

    /// Ordered list of options selected on a ``FlowScreenType/multiChoice`` screen.
    case choices([String])

    /// Human-readable representation of the answer value.
    public var description: String {
        switch self {
        case .text(let value), .choice(let value):
            value
        case .choices(let values):
            values.joined(separator: ", ")
        }
    }

    /// Returns the underlying string when the answer is `.text` or `.choice`; otherwise `nil`.
    public var stringValue: String? {
        switch self {
        case .text(let value), .choice(let value):
            value
        case .choices:
            nil
        }
    }

    /// Returns the selected string array when the answer is `.choices`; otherwise `nil`.
    public var arrayValue: [String]? {
        switch self {
        case .choices(let values):
            values
        case .text, .choice:
            nil
        }
    }
}

/// The completed payload emitted when a user finishes a ``NotebookFlow``.
///
/// Use ``text(_:)``, ``choice(_:)``, and ``choices(_:)`` for convenient typed lookups by screen ID,
/// or inspect ``answers`` directly.
public struct FlowResult: Codable, Equatable, Sendable {
    /// The ``NotebookFlow/name`` of the completed flow.
    public let flowName: String

    /// All collected answers keyed by ``FlowScreen/id``.
    public let answers: [String: FlowAnswer]

    /// Creates a flow completion result.
    ///
    /// - Parameters:
    ///   - flowName: Name of the completed flow.
    ///   - answers: Collected answers keyed by screen ID.
    public init(flowName: String, answers: [String: FlowAnswer]) {
        self.flowName = flowName
        self.answers = answers
    }

    /// Returns the text entered on an `.input` screen with the given ID, or `nil` if absent.
    public func text(_ screenID: String) -> String? {
        if case .text(let value)? = answers[screenID] {
            return value
        }
        return nil
    }

    /// Returns the option chosen on a `.choice` screen with the given ID, or `nil` if absent.
    public func choice(_ screenID: String) -> String? {
        if case .choice(let value)? = answers[screenID] {
            return value
        }
        return nil
    }

    /// Returns the options selected on a `.multiChoice` screen with the given ID, or an empty array if absent.
    public func choices(_ screenID: String) -> [String] {
        if case .choices(let values)? = answers[screenID] {
            return values
        }
        return []
    }
}
