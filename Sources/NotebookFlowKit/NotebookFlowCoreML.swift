import Foundation
#if canImport(CoreML)
import CoreML
#endif
#if canImport(NaturalLanguage)
import NaturalLanguage
#endif

/// High-level category of user flow inferred by Core ML or the flow agent.
public enum FlowDomain: String, Codable, Equatable, CaseIterable, Sendable {
    /// First-run personalization and welcome sequence.
    case onboarding

    /// Multi-question feedback, research, or pulse survey.
    case survey

    /// Knowledge check, assessment, or Trivia/study quiz.
    case quiz

    /// Step-by-step configuration or workspace setup wizard.
    case setupWizard

    /// Educational lesson, flashcards, or study plan flow.
    case learning

    /// Health, mindfulness, fitness, or habit check-in flow.
    case wellness

    /// Task planning, focus routine, or workflow automation setup.
    case productivity

    /// Human-readable title for display in UIs and diagnostics.
    public var displayTitle: String {
        switch self {
        case .onboarding: "Onboarding"
        case .survey: "Survey"
        case .quiz: "Quiz"
        case .setupWizard: "Setup Wizard"
        case .learning: "Learning"
        case .wellness: "Wellness"
        case .productivity: "Productivity"
        }
    }

    /// Suggested built-in ``NotebookFlowTheme`` matching the domain's visual character.
    public var suggestedTheme: NotebookFlowTheme {
        switch self {
        case .onboarding, .productivity:
            .ocean
        case .learning, .wellness:
            .forest
        case .survey, .quiz:
            .warm
        case .setupWizard:
            .basic
        }
    }

    /// Name of the suggested built-in theme preset.
    public var suggestedThemeName: String {
        switch self {
        case .onboarding, .productivity:
            "ocean"
        case .learning, .wellness:
            "forest"
        case .survey, .quiz:
            "warm"
        case .setupWizard:
            "basic"
        }
    }
}

/// Concurrency-safe input feature value passed to a Core ML flow model.
public enum CoreMLFeatureInput: Codable, Equatable, Sendable {
    /// Text or categorical string feature.
    case string(String)

    /// 64-bit integer feature.
    case int(Int64)

    /// Double-precision floating-point feature.
    case double(Double)

    /// Boolean feature (encoded as `1` or `0` for numeric Core ML inputs).
    case bool(Bool)

    /// 1-D dense numeric vector converted into an `MLMultiArray` for Core ML inference.
    case doubleArray([Double])
}

/// Structured prediction output returned by a Core ML classifier or scorer.
public struct CoreMLFlowPrediction: Codable, Equatable, Sendable {
    /// Top predicted class or route label.
    public let label: String

    /// Probability distribution across candidate labels (`0.0...1.0`).
    public let probabilities: [String: Double]

    /// Confidence score for ``label`` (`0.0...1.0`).
    public let confidence: Double

    /// Identifier of the model or engine that produced this prediction.
    public let engineName: String

    /// Creates a structured Core ML prediction result.
    public init(
        label: String,
        probabilities: [String: Double],
        confidence: Double,
        engineName: String = "CoreML"
    ) {
        self.label = label
        self.probabilities = probabilities
        self.confidence = confidence
        self.engineName = engineName
    }
}

/// Errors thrown by Core ML integration components in `NotebookFlowKit`.
public enum NotebookFlowCoreMLError: Error, Equatable, LocalizedError, Sendable {
    /// Core ML is unavailable on the current platform.
    case coreMLUnavailable

    /// The specified `.mlmodelc` or `.mlpackage` resource could not be found in the bundle.
    case modelNotFound(String)

    /// The Core ML model failed to load or compile.
    case modelLoadFailed(String)

    /// Feature preparation or model prediction failed.
    case predictionFailed(String)

    /// The model output did not contain a recognizable string/integer label or probability dictionary.
    case missingLabelOutput

    public var errorDescription: String? {
        switch self {
        case .coreMLUnavailable:
            "Core ML is not available on this platform."
        case .modelNotFound(let name):
            "Could not find Core ML model '\(name)' in the target bundle."
        case .modelLoadFailed(let reason):
            "Failed to load Core ML model: \(reason)"
        case .predictionFailed(let reason):
            "Core ML prediction failed: \(reason)"
        case .missingLabelOutput:
            "The Core ML model output did not expose a predicted label feature."
        }
    }
}

/// Protocol adopted by on-device Core ML classifiers that infer intents, domains, or routes from text and flow answers.
public protocol NotebookFlowCoreMLPredictor: Sendable {
    /// Predicts a label and probability distribution from natural-language text.
    func predict(text: String) async throws -> CoreMLFlowPrediction

    /// Predicts a label and probability distribution from structured feature inputs.
    func predict(features: [String: CoreMLFeatureInput]) async throws -> CoreMLFlowPrediction
}

public extension NotebookFlowCoreMLPredictor {
    /// Converts collected ``FlowResult`` answers into ``CoreMLFeatureInput`` features and runs prediction.
    func predict(result: FlowResult) async throws -> CoreMLFlowPrediction {
        var features: [String: CoreMLFeatureInput] = [
            "flow_name": .string(result.flowName),
            "answer_count": .int(Int64(result.answers.count)),
        ]

        var combinedText: [String] = []
        for (screenID, answer) in result.answers.sorted(by: { $0.key < $1.key }) {
            switch answer {
            case .text(let value), .choice(let value):
                features[screenID] = .string(value)
                combinedText.append("\(screenID): \(value)")
            case .choices(let values):
                let joined = values.joined(separator: ", ")
                features[screenID] = .string(joined)
                features["\(screenID)_count"] = .int(Int64(values.count))
                combinedText.append("\(screenID): \(joined)")
            }
        }

        if features.count <= 2, !combinedText.isEmpty {
            return try await predict(text: combinedText.joined(separator: ". "))
        }

        features["combined_text"] = .string(combinedText.joined(separator: ". "))
        return try await predict(features: features)
    }
}

/// Thread-safe actor that loads and executes custom `.mlmodelc`, `.mlmodel`, or `.mlpackage` Core ML models
/// (including Create ML Text Classifiers via `NLModel` and tabular `MLModel` pipelines).
///
/// All `MLModel` and `NLModel` instances remain strictly isolated inside this actor, making Core ML
/// inference 100% Swift 6 `Sendable`-safe across SwiftUI views and background tasks.
///
/// ```swift
/// let classifier = try NotebookFlowCoreMLRunner(modelName: "IntentClassifier", bundle: .main)
/// let prediction = try await classifier.predict(text: "Help me set up a daily meditation timer")
/// print(prediction.label, prediction.confidence)
/// ```
public actor NotebookFlowCoreMLRunner: NotebookFlowCoreMLPredictor {
    private let modelURL: URL
    private let textInputFeatureName: String
    private let labelOutputFeatureName: String?
    private let probabilitiesOutputFeatureName: String?

    #if canImport(CoreML)
    private var loadedMLModel: MLModel?
    #endif
    #if canImport(NaturalLanguage)
    private var loadedNLModel: NLModel?
    private var didAttemptNLLoad = false
    #endif

    /// Creates a runner for a Core ML model at a known file `URL` (`.mlmodelc`, `.mlmodel`, or `.mlpackage`).
    ///
    /// - Parameters:
    ///   - modelURL: URL to a compiled `.mlmodelc` directory or source `.mlmodel` / `.mlpackage`.
    ///   - textInputFeatureName: Input feature name used when calling ``predict(text:)`` on a raw `MLModel` (`"text"` by default).
    ///   - labelOutputFeatureName: Optional explicit output feature name for the predicted class label. Auto-detected when `nil`.
    ///   - probabilitiesOutputFeatureName: Optional explicit output feature name for class probabilities. Auto-detected when `nil`.
    public init(
        modelURL: URL,
        textInputFeatureName: String = "text",
        labelOutputFeatureName: String? = nil,
        probabilitiesOutputFeatureName: String? = nil
    ) {
        self.modelURL = modelURL
        self.textInputFeatureName = textInputFeatureName
        self.labelOutputFeatureName = labelOutputFeatureName
        self.probabilitiesOutputFeatureName = probabilitiesOutputFeatureName
    }

    /// Creates a runner by locating a `.mlmodelc`, `.mlpackage`, or `.mlmodel` resource inside `bundle`.
    public init(
        modelName: String,
        bundle: Bundle = .main,
        textInputFeatureName: String = "text",
        labelOutputFeatureName: String? = nil,
        probabilitiesOutputFeatureName: String? = nil
    ) throws {
        let extensions = ["mlmodelc", "mlpackage", "mlmodel"]
        var resolvedURL: URL?
        for ext in extensions {
            if let candidate = bundle.url(forResource: modelName, withExtension: ext) {
                resolvedURL = candidate
                break
            }
        }

        guard let url = resolvedURL else {
            throw NotebookFlowCoreMLError.modelNotFound(modelName)
        }

        self.init(
            modelURL: url,
            textInputFeatureName: textInputFeatureName,
            labelOutputFeatureName: labelOutputFeatureName,
            probabilitiesOutputFeatureName: probabilitiesOutputFeatureName
        )
    }

    public func predict(text: String) async throws -> CoreMLFlowPrediction {
        #if canImport(CoreML)
        let compiledURL = try await prepareCompiledURL()

        #if canImport(NaturalLanguage)
        if !didAttemptNLLoad {
            didAttemptNLLoad = true
            loadedNLModel = try? NLModel(contentsOf: compiledURL)
        }

        if let nlModel = loadedNLModel {
            let hypotheses = nlModel.predictedLabelHypotheses(for: text, maximumCount: 8)
            if let best = hypotheses.max(by: { $0.value < $1.value }) {
                return CoreMLFlowPrediction(
                    label: best.key,
                    probabilities: hypotheses,
                    confidence: best.value,
                    engineName: "CoreML+NLModel"
                )
            }
            if let singleLabel = nlModel.predictedLabel(for: text) {
                return CoreMLFlowPrediction(
                    label: singleLabel,
                    probabilities: [singleLabel: 1.0],
                    confidence: 1.0,
                    engineName: "CoreML+NLModel"
                )
            }
        }
        #endif

        return try await predict(features: [textInputFeatureName: .string(text)])
        #else
        throw NotebookFlowCoreMLError.coreMLUnavailable
        #endif
    }

    public func predict(features: [String: CoreMLFeatureInput]) async throws -> CoreMLFlowPrediction {
        #if canImport(CoreML)
        let model = try await ensureMLModel()
        let rawDictionary = try Self.makeFeatureDictionary(from: features)

        let provider: MLDictionaryFeatureProvider
        do {
            provider = try MLDictionaryFeatureProvider(dictionary: rawDictionary)
        } catch {
            throw NotebookFlowCoreMLError.predictionFailed(error.localizedDescription)
        }

        let output: any MLFeatureProvider
        do {
            output = try model.prediction(from: provider)
        } catch {
            throw NotebookFlowCoreMLError.predictionFailed(error.localizedDescription)
        }

        return try Self.extractPrediction(
            from: output,
            preferredLabelKey: labelOutputFeatureName,
            preferredProbabilitiesKey: probabilitiesOutputFeatureName
        )
        #else
        throw NotebookFlowCoreMLError.coreMLUnavailable
        #endif
    }

    #if canImport(CoreML)
    private func prepareCompiledURL() async throws -> URL {
        if modelURL.pathExtension == "mlmodelc" {
            return modelURL
        }
        do {
            return try await MLModel.compileModel(at: modelURL)
        } catch {
            throw NotebookFlowCoreMLError.modelLoadFailed(error.localizedDescription)
        }
    }

    private func ensureMLModel() async throws -> MLModel {
        if let loadedMLModel {
            return loadedMLModel
        }
        let compiledURL = try await prepareCompiledURL()
        do {
            let config = MLModelConfiguration()
            let model = try MLModel(contentsOf: compiledURL, configuration: config)
            loadedMLModel = model
            return model
        } catch {
            throw NotebookFlowCoreMLError.modelLoadFailed(error.localizedDescription)
        }
    }

    private static func makeFeatureDictionary(from features: [String: CoreMLFeatureInput]) throws -> [String: Any] {
        var result: [String: Any] = [:]
        for (key, value) in features {
            switch value {
            case .string(let text):
                result[key] = MLFeatureValue(string: text)
            case .int(let number):
                result[key] = MLFeatureValue(int64: number)
            case .double(let number):
                result[key] = MLFeatureValue(double: number)
            case .bool(let flag):
                result[key] = MLFeatureValue(int64: flag ? 1 : 0)
            case .doubleArray(let values):
                let multiArray = try MLMultiArray(
                    shape: [NSNumber(value: values.count)],
                    dataType: .double
                )
                for (index, element) in values.enumerated() {
                    multiArray[index] = NSNumber(value: element)
                }
                result[key] = MLFeatureValue(multiArray: multiArray)
            }
        }
        return result
    }

    private static func extractPrediction(
        from output: any MLFeatureProvider,
        preferredLabelKey: String?,
        preferredProbabilitiesKey: String?
    ) throws -> CoreMLFlowPrediction {
        var probabilities: [String: Double] = [:]
        var detectedLabel: String?

        let names = Array(output.featureNames).sorted()

        if let probKey = preferredProbabilitiesKey,
           let val = output.featureValue(for: probKey),
           val.type == .dictionary {
            probabilities = convertProbabilityDictionary(val.dictionaryValue)
        } else {
            for name in names {
                if let val = output.featureValue(for: name), val.type == .dictionary {
                    probabilities = convertProbabilityDictionary(val.dictionaryValue)
                    if !probabilities.isEmpty { break }
                }
            }
        }

        if let labelKey = preferredLabelKey,
           let val = output.featureValue(for: labelKey) {
            detectedLabel = stringFromFeatureValue(val)
        } else {
            for name in names {
                if let val = output.featureValue(for: name),
                   let label = stringFromFeatureValue(val) {
                    detectedLabel = label
                    break
                }
            }
        }

        if detectedLabel == nil, let top = probabilities.max(by: { $0.value < $1.value }) {
            detectedLabel = top.key
        }

        guard let label = detectedLabel else {
            throw NotebookFlowCoreMLError.missingLabelOutput
        }

        let confidence = probabilities[label] ?? (probabilities.values.max() ?? 1.0)
        let normalizedProbabilities = probabilities.isEmpty ? [label: confidence] : probabilities

        return CoreMLFlowPrediction(
            label: label,
            probabilities: normalizedProbabilities,
            confidence: confidence,
            engineName: "CoreML"
        )
    }

    private static func stringFromFeatureValue(_ value: MLFeatureValue) -> String? {
        switch value.type {
        case .string:
            return value.stringValue.isEmpty ? nil : value.stringValue
        case .int64:
            return String(value.int64Value)
        default:
            return nil
        }
    }

    private static func convertProbabilityDictionary(_ raw: [AnyHashable: NSNumber]) -> [String: Double] {
        var result: [String: Double] = [:]
        for (key, number) in raw {
            result[String(describing: key)] = number.doubleValue
        }
        return result
    }
    #endif
}

/// Zero-configuration on-device domain and intent classifier powered by Core ML `MLMultiArray` tensor scoring
/// and Apple's `NaturalLanguage` word embeddings.
///
/// `OnDeviceFlowDomainClassifier` works immediately out of the box on every iOS 16+ and macOS 13+ device or
/// simulator without bundling a large binary `.mlmodel` asset, while implementing the exact same
/// ``NotebookFlowCoreMLPredictor`` interface as ``NotebookFlowCoreMLRunner``.
public struct OnDeviceFlowDomainClassifier: NotebookFlowCoreMLPredictor, Sendable {
    public init() {}

    public func predict(text: String) async throws -> CoreMLFlowPrediction {
        let scores = Self.scoreDomains(for: text)
        let probabilities = Self.computeCoreMLSoftmax(for: scores)
        let best = probabilities.max(by: { $0.value < $1.value }) ?? (key: FlowDomain.onboarding.rawValue, value: 1.0)

        return CoreMLFlowPrediction(
            label: best.key,
            probabilities: probabilities,
            confidence: best.value,
            engineName: "CoreML+NaturalLanguage"
        )
    }

    public func predict(features: [String: CoreMLFeatureInput]) async throws -> CoreMLFlowPrediction {
        if case .string(let combined)? = features["combined_text"], !combined.isEmpty {
            return try await predict(text: combined)
        }
        if case .string(let text)? = features["text"], !text.isEmpty {
            return try await predict(text: text)
        }

        let joined = features
            .sorted(by: { $0.key < $1.key })
            .compactMap { key, value -> String? in
                if case .string(let s) = value { return "\(key) \(s)" }
                return nil
            }
            .joined(separator: " ")

        return try await predict(text: joined.isEmpty ? "onboarding setup" : joined)
    }

    /// Classifies a natural-language prompt directly into a typed ``FlowDomain`` and confidence score.
    public func classifyDomain(for text: String) async -> (domain: FlowDomain, prediction: CoreMLFlowPrediction) {
        let fallback = CoreMLFlowPrediction(
            label: FlowDomain.onboarding.rawValue,
            probabilities: [FlowDomain.onboarding.rawValue: 1.0],
            confidence: 1.0,
            engineName: "CoreML+NaturalLanguage"
        )
        let prediction = (try? await predict(text: text)) ?? fallback
        let domain = FlowDomain(rawValue: prediction.label) ?? .onboarding
        return (domain, prediction)
    }

    private static let domainExemplars: [(domain: FlowDomain, anchor: String, keywords: [String: Double])] = [
        (
            .onboarding,
            "welcome new user onboarding personalize profile get started",
            [
                "onboard": 2.6, "onboarding": 2.8, "welcome": 2.2, "personalize": 2.0,
                "signup": 2.0, "first-time": 2.0, "intro": 1.6, "introduction": 1.6, "profile": 1.5,
            ]
        ),
        (
            .survey,
            "customer feedback survey satisfaction rating questionnaire opinion",
            [
                "survey": 3.0, "feedback": 2.6, "nps": 2.6, "questionnaire": 2.6,
                "satisfaction": 2.3, "poll": 2.2, "opinion": 2.0, "churn": 2.2, "research": 1.8,
            ]
        ),
        (
            .quiz,
            "knowledge quiz test trivia exam assessment score questions",
            [
                "quiz": 3.2, "trivia": 2.8, "exam": 2.5, "assessment": 2.5,
                "test": 2.0, "knowledge": 2.0, "question": 1.4, "grade": 2.0, "flashcard": 2.2,
            ]
        ),
        (
            .setupWizard,
            "configure workspace setup wizard permissions account integration api",
            [
                "wizard": 3.0, "setup": 2.4, "configure": 2.6, "configuration": 2.5,
                "workspace": 2.3, "integration": 2.2, "install": 2.0, "connect": 1.8, "settings": 1.8,
            ]
        ),
        (
            .learning,
            "study course language lesson curriculum practice tutorial skill",
            [
                "learn": 2.5, "learning": 2.7, "study": 2.7, "course": 2.4,
                "lesson": 2.4, "language": 2.1, "tutor": 2.3, "practice": 2.0, "curriculum": 2.4,
            ]
        ),
        (
            .wellness,
            "meditation fitness workout sleep mindfulness health breathing habit",
            [
                "fitness": 2.8, "workout": 2.8, "meditation": 3.0, "mindfulness": 3.0,
                "wellness": 2.8, "health": 2.4, "sleep": 2.4, "breathing": 2.5, "injury": 2.2, "yoga": 2.6,
            ]
        ),
        (
            .productivity,
            "focus deep work tasks calendar habits daily routine timer goals",
            [
                "focus": 2.6, "productivity": 2.9, "task": 2.2, "tasks": 2.2,
                "pomodoro": 2.7, "routine": 2.3, "distraction": 2.3, "schedule": 2.1, "deep work": 2.8,
            ]
        ),
    ]

    private static func scoreDomains(for rawText: String) -> [(FlowDomain, Double)] {
        let lowered = rawText.lowercased()
        let tokens = lowered
            .components(separatedBy: CharacterSet.alphanumerics.inverted)
            .filter { !$0.isEmpty }

        #if canImport(NaturalLanguage)
        let wordEmbedding = NLEmbedding.wordEmbedding(for: .english)
        #endif

        return domainExemplars.map { entry in
            var score = 0.35 // Base prior

            for (keyword, weight) in entry.keywords {
                if keyword.contains(" ") {
                    if lowered.contains(keyword) {
                        score += weight
                    }
                } else if tokens.contains(keyword) {
                    score += weight
                } else if tokens.contains(where: { $0.hasPrefix(keyword) || keyword.hasPrefix($0) && $0.count >= 4 }) {
                    score += weight * 0.65
                }
            }

            #if canImport(NaturalLanguage)
            if let embedding = wordEmbedding {
                let anchorWords = entry.anchor.split(separator: " ").map(String.init)
                var similaritySum = 0.0
                var pairCount = 0
                for token in tokens.prefix(16) where token.count >= 4 {
                    for anchor in anchorWords {
                        let dist = embedding.distance(between: token, and: anchor)
                        if dist < 1.25 {
                            similaritySum += max(0, 1.25 - dist)
                            pairCount += 1
                        }
                    }
                }
                if pairCount > 0 {
                    score += min(2.2, similaritySum * 0.45)
                }
            }
            #endif

            return (entry.domain, score)
        }
    }

    private static func computeCoreMLSoftmax(for logits: [(FlowDomain, Double)]) -> [String: Double] {
        guard !logits.isEmpty else { return [:] }
        let maxLogit = logits.map(\.1).max() ?? 0.0

        #if canImport(CoreML)
        if let array = try? MLMultiArray(shape: [NSNumber(value: logits.count)], dataType: .double) {
            var sumExp = 0.0
            for (index, item) in logits.enumerated() {
                let expVal = exp(item.1 - maxLogit)
                array[index] = NSNumber(value: expVal)
                sumExp += expVal
            }

            var distribution: [String: Double] = [:]
            let normalizer = max(sumExp, 1e-9)
            for (index, item) in logits.enumerated() {
                distribution[item.0.rawValue] = array[index].doubleValue / normalizer
            }
            return distribution
        }
        #endif

        let exps = logits.map { ($0.0.rawValue, exp($0.1 - maxLogit)) }
        let sum = max(exps.reduce(0.0) { $0 + $1.1 }, 1e-9)
        return Dictionary(uniqueKeysWithValues: exps.map { ($0.0, $0.1 / sum) })
    }
}

/// Resolves conditional ``FlowScreen`` transitions using a Core ML classifier when exact string matching
/// does not match a user's freeform answer.
///
/// For example, on an `.input` screen whose `routes` dictionary has keys `"billing"`, `"technical"`, and `"default"`,
/// `CoreMLRouteResolver` classifies the user's sentence (`"I was charged twice last month"`) into `"billing"` and
/// returns the corresponding target screen ID.
public struct CoreMLRouteResolver: Sendable {
    private let predictor: any NotebookFlowCoreMLPredictor
    private let minimumConfidence: Double

    /// Creates a Core ML route resolver.
    ///
    /// - Parameters:
    ///   - predictor: Core ML predictor used to classify freeform answers.
    ///   - minimumConfidence: Minimum confidence (`0.0...1.0`) required to accept a predicted route key before falling back to `screen.next`.
    public init(
        predictor: any NotebookFlowCoreMLPredictor = OnDeviceFlowDomainClassifier(),
        minimumConfidence: Double = 0.35
    ) {
        self.predictor = predictor
        self.minimumConfidence = minimumConfidence
    }

    /// Resolves the next screen identifier for `screen` given `answer`, consulting Core ML when direct route lookup misses.
    public func resolveNextScreenID(for screen: FlowScreen, answer: FlowAnswer?) async -> String? {
        guard !screen.routes.isEmpty else {
            return screen.next
        }

        // Exact match takes priority
        switch answer {
        case .choice(let value):
            if let exact = screen.routes[value] { return exact }
        case .choices(let values):
            if let exact = values.compactMap({ screen.routes[$0] }).first { return exact }
        case .text(let value):
            if let exact = screen.routes[value] { return exact }
        case nil:
            return screen.next
        }

        // Fall back to Core ML classification on the answer text
        guard let text = answer?.description, !text.isEmpty,
              let prediction = try? await predictor.predict(text: text),
              prediction.confidence >= minimumConfidence else {
            return screen.next
        }

        if let directTarget = screen.routes[prediction.label] {
            return directTarget
        }

        if let caseInsensitiveMatch = screen.routes.first(where: {
            $0.key.caseInsensitiveCompare(prediction.label) == .orderedSame
        }) {
            return caseInsensitiveMatch.value
        }

        return screen.next
    }
}
