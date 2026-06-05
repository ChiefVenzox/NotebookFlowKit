import Foundation

public struct NotebookFlow: Codable, Equatable, Sendable {
    public let name: String
    public let screens: [FlowScreen]

    public init(name: String, screens: [FlowScreen]) {
        self.name = name
        self.screens = screens
    }
}

public struct FlowScreen: Codable, Equatable, Identifiable, Sendable {
    public let id: String
    public let type: FlowScreenType
    public let title: String
    public let subtitle: String?
    public let options: [String]
    public let placeholder: String?
    public let next: String?
    public let required: Bool

    public init(
        id: String,
        type: FlowScreenType,
        title: String,
        subtitle: String? = nil,
        options: [String] = [],
        placeholder: String? = nil,
        next: String? = nil,
        required: Bool? = nil
    ) {
        self.id = id
        self.type = type
        self.title = title
        self.subtitle = subtitle
        self.options = options
        self.placeholder = placeholder
        self.next = next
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
        next = try container.decodeIfPresent(String.self, forKey: .next)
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
        try container.encodeIfPresent(next, forKey: .next)
        if required != type.defaultRequired {
            try container.encode(required, forKey: .required)
        }
    }
}

public enum FlowScreenType: String, Codable, Equatable, Sendable {
    case text
    case choice
    case multiChoice
    case input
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

public enum FlowAnswer: Codable, Equatable, Sendable, CustomStringConvertible {
    case text(String)
    case choice(String)
    case choices([String])

    public var description: String {
        switch self {
        case .text(let value), .choice(let value):
            value
        case .choices(let values):
            values.joined(separator: ", ")
        }
    }

    public var stringValue: String? {
        switch self {
        case .text(let value), .choice(let value):
            value
        case .choices:
            nil
        }
    }

    public var arrayValue: [String]? {
        switch self {
        case .choices(let values):
            values
        case .text, .choice:
            nil
        }
    }
}

public struct FlowResult: Equatable, Sendable {
    public let flowName: String
    public let answers: [String: FlowAnswer]

    public init(flowName: String, answers: [String: FlowAnswer]) {
        self.flowName = flowName
        self.answers = answers
    }
}
