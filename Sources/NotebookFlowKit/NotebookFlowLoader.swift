import Foundation

public enum NotebookFlowError: Error, Equatable, LocalizedError, Sendable {
    case emptyFlow
    case duplicateScreenID(String)
    case missingNextScreen(from: String, next: String)
    case missingOptions(screenID: String)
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

public struct NotebookFlowLoader: Sendable {
    private let decoder: JSONDecoder

    public init(decoder: JSONDecoder = JSONDecoder()) {
        self.decoder = decoder
    }

    public func load(named fileName: String, bundle: Bundle = .main) throws -> NotebookFlow {
        guard let url = bundle.flowJSONURL(named: fileName) else {
            throw NotebookFlowError.fileNotFound(fileName)
        }

        return try load(from: url)
    }

    public func load(from url: URL) throws -> NotebookFlow {
        let data = try Data(contentsOf: url)
        return try decode(data)
    }

    public func decode(_ data: Data) throws -> NotebookFlow {
        let flow = try decoder.decode(NotebookFlow.self, from: data)
        try flow.validate()
        return flow
    }
}

public extension NotebookFlow {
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
        let url = URL(fileURLWithPath: fileName)
        let baseName = url.deletingPathExtension().lastPathComponent
        let providedExtension = url.pathExtension.isEmpty ? nil : url.pathExtension

        if let providedExtension {
            return self.url(forResource: baseName, withExtension: providedExtension)
        }

        return self.url(forResource: fileName, withExtension: nil)
            ?? self.url(forResource: fileName, withExtension: "json")
    }
}
