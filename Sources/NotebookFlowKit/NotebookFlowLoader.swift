import Foundation

/// Validation and resource-loading errors thrown by ``NotebookFlowLoader`` and ``NotebookFlow/validate()``.
public enum NotebookFlowError: Error, Equatable, LocalizedError, Sendable {
    /// The flow contains zero screens.
    case emptyFlow

    /// Two or more screens share the same `id`.
    case duplicateScreenID(String)

    /// A `next` target or conditional route points to a screen `id` that does not exist in the flow.
    case missingNextScreen(from: String, next: String)

    /// A `.choice` or `.multiChoice` screen has an empty `options` array.
    case missingOptions(screenID: String)

    /// The requested JSON resource could not be found in the target `Bundle`.
    case fileNotFound(String)

    public var errorDescription: String? {
        switch self {
        case .emptyFlow:
            "A notebook flow must contain at least one screen."
        case .duplicateScreenID(let id):
            "The flow contains more than one screen with id '\(id)'."
        case .missingNextScreen(let from, let next):
            "Screen '\(from)' points to missing next screen '\(next)'."
        case .missingOptions(let screenID):
            "Screen '\(screenID)' requires at least one option."
        case .fileNotFound(let fileName):
            "Could not find flow JSON file '\(fileName)'."
        }
    }
}

/// Loads, decodes, and validates ``NotebookFlow`` definitions from bundles, file URLs, strings, or raw JSON `Data`.
///
/// `NotebookFlowLoader` is lightweight, stateless, and `Sendable`, making it safe to use from any
/// Swift concurrency context, SwiftUI view initializer, or unit test.
///
/// ```swift
/// let loader = NotebookFlowLoader()
/// let flow = try loader.load(named: "starter_flow", bundle: .main)
/// ```
public struct NotebookFlowLoader: Sendable {
    /// Creates a new JSON flow loader.
    public init() {}

    /// Loads and validates a JSON flow resource from a `Bundle`.
    ///
    /// The `.json` file extension is optional—passing `"starter_flow"` or `"starter_flow.json"` both work.
    /// Subdirectory paths such as `"Flows/starter_flow"` are also checked automatically if the resource
    /// is stored in a folder reference.
    ///
    /// - Parameters:
    ///   - fileName: Resource file name, with or without the `.json` extension.
    ///   - bundle: The bundle containing the JSON file (`.main` by default, or `.module` inside a Swift Package target).
    /// - Returns: A decoded and validated ``NotebookFlow``.
    /// - Throws: ``NotebookFlowError/fileNotFound(_:)``, `DecodingError`, or any ``NotebookFlowError`` validation error.
    public func load(named fileName: String, bundle: Bundle = .main) throws -> NotebookFlow {
        guard let url = bundle.flowJSONURL(named: fileName) else {
            throw NotebookFlowError.fileNotFound(fileName)
        }

        return try load(from: url)
    }

    /// Loads and validates a ``NotebookFlow`` from a local file `URL`.
    ///
    /// - Parameter url: File URL pointing to a UTF-8 encoded NotebookFlow JSON file.
    /// - Returns: A decoded and validated ``NotebookFlow``.
    public func load(from url: URL) throws -> NotebookFlow {
        let data = try Data(contentsOf: url)
        return try decode(data)
    }

    /// Decodes and validates a ``NotebookFlow`` from a UTF-8 JSON string.
    ///
    /// - Parameter jsonString: Raw JSON string representing a flow.
    /// - Returns: A decoded and validated ``NotebookFlow``.
    public func decode(jsonString: String) throws -> NotebookFlow {
        try decode(Data(jsonString.utf8))
    }

    /// Decodes and validates a ``NotebookFlow`` from raw JSON `Data`.
    ///
    /// - Parameter data: UTF-8 JSON bytes representing a flow.
    /// - Returns: A decoded and validated ``NotebookFlow``.
    public func decode(_ data: Data) throws -> NotebookFlow {
        let flow = try JSONDecoder().decode(NotebookFlow.self, from: data)
        try flow.validate()
        return flow
    }
}

public extension NotebookFlow {
    /// Validates structural integrity of the flow before presentation.
    ///
    /// Checks that:
    /// 1. ``screens`` is non-empty.
    /// 2. Every ``FlowScreen/id`` is unique.
    /// 3. Every `.choice` and `.multiChoice` screen defines at least one option.
    /// 4. Every ``FlowScreen/next`` and conditional ``FlowScreen/routes`` destination points to a valid screen `id`.
    ///
    /// - Throws: ``NotebookFlowError`` when any structural invariant is violated.
    func validate() throws {
        guard !screens.isEmpty else {
            throw NotebookFlowError.emptyFlow
        }

        var ids = Set<String>()
        for screen in screens {
            guard ids.insert(screen.id).inserted else {
                throw NotebookFlowError.duplicateScreenID(screen.id)
            }

            if screen.type == .choice || screen.type == .multiChoice {
                guard !screen.options.isEmpty else {
                    throw NotebookFlowError.missingOptions(screenID: screen.id)
                }
            }
        }

        for screen in screens {
            if let next = screen.next, !ids.contains(next) {
                throw NotebookFlowError.missingNextScreen(from: screen.id, next: next)
            }

            for next in screen.routes.values where !ids.contains(next) {
                throw NotebookFlowError.missingNextScreen(from: screen.id, next: next)
            }
        }
    }
}

private extension Bundle {
    func flowJSONURL(named fileName: String) -> URL? {
        let nsPath = fileName as NSString
        let directory = nsPath.deletingLastPathComponent
        let subdirectory: String? = directory.isEmpty ? nil : directory
        let lastComponent = nsPath.lastPathComponent
        let baseName = (lastComponent as NSString).deletingPathExtension
        let ext = (lastComponent as NSString).pathExtension
        let providedExtension: String? = ext.isEmpty ? nil : ext

        if let providedExtension {
            if let direct = self.url(forResource: baseName, withExtension: providedExtension) {
                return direct
            }
            if let subdirectory {
                return self.url(forResource: baseName, withExtension: providedExtension, subdirectory: subdirectory)
            }
            return nil
        }

        if let direct = self.url(forResource: fileName, withExtension: nil)
            ?? self.url(forResource: fileName, withExtension: "json") {
            return direct
        }

        if let subdirectory {
            return self.url(forResource: baseName, withExtension: nil, subdirectory: subdirectory)
                ?? self.url(forResource: baseName, withExtension: "json", subdirectory: subdirectory)
        }

        return nil
    }
}
