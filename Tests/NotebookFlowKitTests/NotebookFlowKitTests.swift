import XCTest
@testable import NotebookFlowKit

final class NotebookFlowKitTests: XCTestCase {
    func testDecodesStarterFlowJSON() throws {
        let flow = try NotebookFlowLoader().decode(Self.starterFlowData)

        XCTAssertEqual(flow.name, "StarterFlow")
        XCTAssertEqual(flow.screens.count, 4)
        XCTAssertEqual(flow.screens[0].type, .text)
        XCTAssertEqual(flow.screens[1].type, .choice)
        XCTAssertEqual(flow.screens[1].options, ["Focus", "Fitness", "Learning"])
        XCTAssertEqual(flow.screens[1].next, "name")
        XCTAssertEqual(flow.screens[1].routes, [:])
        XCTAssertEqual(flow.screens[2].type, .input)
        XCTAssertEqual(flow.screens[3].type, .completion)
    }

    func testDecodesJSONStringWithSchemaProperty() throws {
        let json = """
        {
          "$schema": "../Schema/notebook-flow.schema.json",
          "name": "SchemaFlow",
          "screens": [
            {
              "id": "welcome",
              "type": "text",
              "title": "Welcome",
              "next": "done"
            },
            {
              "id": "done",
              "type": "completion",
              "title": "All done"
            }
          ]
        }
        """

        let flow = try NotebookFlowLoader().decode(jsonString: json)
        XCTAssertEqual(flow.name, "SchemaFlow")
        XCTAssertEqual(flow.screens.count, 2)
    }

    func testDecodesMultiChoiceAliases() throws {
        let json = """
        {
          "name": "Aliases",
          "screens": [
            {
              "id": "topics",
              "type": "multi_choice",
              "title": "Pick topics",
              "options": ["SwiftUI", "Python"],
              "next": "done"
            },
            {
              "id": "done",
              "type": "done",
              "title": "Done"
            }
          ]
        }
        """

        let flow = try NotebookFlowLoader().decode(Data(json.utf8))

        XCTAssertEqual(flow.screens[0].type, .multiChoice)
        XCTAssertEqual(flow.screens[1].type, .completion)
    }

    @MainActor
    func testFlowNavigationCollectsAnswers() throws {
        let flow = try NotebookFlowLoader().decode(Self.starterFlowData)
        let manager = FlowStateManager(flow: flow)

        XCTAssertEqual(manager.currentScreen?.id, "welcome")
        XCTAssertEqual(manager.currentStepIndex, 1)
        XCTAssertEqual(manager.totalScreens, 4)
        XCTAssertEqual(manager.progressFraction, 0.25, accuracy: 0.001)
        XCTAssertEqual(manager.visitedScreenIDs, ["welcome"])

        XCTAssertEqual(manager.advance(), .advanced(to: flow.screens[1]))
        XCTAssertEqual(manager.currentScreen?.id, "goal")
        XCTAssertEqual(manager.progressFraction, 0.5, accuracy: 0.001)
        XCTAssertEqual(manager.advance(), .blocked)

        manager.selectChoice("Learning", for: "goal")
        XCTAssertEqual(manager.advance(), .advanced(to: flow.screens[2]))

        manager.setText("Ayla", for: "name")
        XCTAssertEqual(manager.advance(), .advanced(to: flow.screens[3]))
        XCTAssertEqual(manager.visitedScreenIDs, ["welcome", "goal", "name", "done"])

        let completion = manager.advance()
        guard case .completed(let result) = completion else {
            return XCTFail("Expected completion event.")
        }

        XCTAssertTrue(manager.isCompleted)
        XCTAssertEqual(result.flowName, "StarterFlow")
        XCTAssertEqual(result.answers["goal"], .choice("Learning"))
        XCTAssertEqual(result.answers["name"], .text("Ayla"))
        XCTAssertEqual(result.choice("goal"), "Learning")
        XCTAssertEqual(result.text("name"), "Ayla")
        XCTAssertEqual(result.choices("goal"), [])
    }

    @MainActor
    func testResetAndLoadNewFlowInStateManager() throws {
        let starter = try NotebookFlowLoader().decode(Self.starterFlowData)
        let conditional = try NotebookFlowLoader().decode(Self.conditionalFlowData)
        let manager = FlowStateManager(flow: starter)

        _ = manager.advance()
        manager.selectChoice("Focus", for: "goal")
        XCTAssertTrue(manager.canGoBack)

        manager.reset()
        XCTAssertEqual(manager.currentScreen?.id, "welcome")
        XCTAssertFalse(manager.canGoBack)
        XCTAssertTrue(manager.answers.isEmpty)

        manager.load(conditional)
        XCTAssertEqual(manager.flow.name, "ConditionalFlow")
        XCTAssertEqual(manager.totalScreens, 5)
        XCTAssertEqual(manager.currentScreen?.id, "welcome")
    }

    @MainActor
    func testMultiChoiceRoutingAndOptionalInput() throws {
        let flow = NotebookFlow(
            name: "Survey",
            screens: [
                FlowScreen(
                    id: "topics",
                    type: .multiChoice,
                    title: "Topics",
                    options: ["Design", "Python", "SwiftUI"],
                    next: "general",
                    routes: ["SwiftUI": "swift_notes", "Python": "python_notes"]
                ),
                FlowScreen(
                    id: "swift_notes",
                    type: .input,
                    title: "Optional note",
                    next: "done",
                    required: false
                ),
                FlowScreen(
                    id: "python_notes",
                    type: .text,
                    title: "Python",
                    next: "done"
                ),
                FlowScreen(
                    id: "general",
                    type: .text,
                    title: "General",
                    next: "done"
                ),
                FlowScreen(
                    id: "done",
                    type: .completion,
                    title: "Done"
                ),
            ]
        )

        try flow.validate()
        let manager = FlowStateManager(flow: flow)

        manager.toggleChoice("Design", for: "topics")
        manager.toggleChoice("SwiftUI", for: "topics")
        XCTAssertEqual(manager.answer(for: "topics")?.arrayValue, ["Design", "SwiftUI"])
        XCTAssertNil(manager.answer(for: "topics")?.stringValue)

        guard case .advanced(let nextScreen) = manager.advance() else {
            return XCTFail("Expected multiChoice route to advance.")
        }
        XCTAssertEqual(nextScreen.id, "swift_notes")

        // Optional input should allow advancing without typing text
        XCTAssertTrue(manager.canAdvance)
        guard case .advanced(let completionScreen) = manager.advance() else {
            return XCTFail("Expected optional input to advance.")
        }
        XCTAssertEqual(completionScreen.id, "done")
    }

    func testFlowResultCodableRoundTrip() throws {
        let original = FlowResult(
            flowName: "RoundTrip",
            answers: [
                "name": .text("Deniz"),
                "goal": .choice("Focus"),
                "topics": .choices(["SwiftUI", "Jupyter"]),
            ]
        )

        let data = try JSONEncoder().encode(original)
        let decoded = try JSONDecoder().decode(FlowResult.self, from: data)
        XCTAssertEqual(decoded, original)
        XCTAssertEqual(decoded.answers["topics"]?.description, "SwiftUI, Jupyter")
    }

    func testThemePresetsAreDistinct() {
        XCTAssertEqual(NotebookFlowTheme.basic, NotebookFlowTheme())
        XCTAssertNotEqual(NotebookFlowTheme.basic, NotebookFlowTheme.ocean)
        XCTAssertNotEqual(NotebookFlowTheme.ocean, NotebookFlowTheme.forest)
        XCTAssertNotEqual(NotebookFlowTheme.forest, NotebookFlowTheme.warm)
    }

    @MainActor
    func testConditionalNavigationUsesSelectedChoiceRoute() throws {
        let flow = try NotebookFlowLoader().decode(Self.conditionalFlowData)
        let manager = FlowStateManager(flow: flow)

        XCTAssertEqual(flow.screens[1].routes["Fitness"], "fitness")
        XCTAssertEqual(flow.screens[1].next, "learning")

        XCTAssertEqual(manager.advance(), .advanced(to: flow.screens[1]))
        manager.selectChoice("Fitness", for: "goal")

        let event = manager.advance()
        guard case .advanced(let screen) = event else {
            return XCTFail("Expected conditional route to advance.")
        }

        XCTAssertEqual(screen.id, "fitness")
    }

    func testValidationRejectsMissingConditionalRouteTarget() throws {
        let json = """
        {
          "name": "BrokenRoutes",
          "screens": [
            {
              "id": "goal",
              "type": "choice",
              "title": "Pick one",
              "options": ["Focus"],
              "next": {
                "Focus": "missing",
                "default": "done"
              }
            },
            {
              "id": "done",
              "type": "completion",
              "title": "Done"
            }
          ]
        }
        """

        XCTAssertThrowsError(try NotebookFlowLoader().decode(Data(json.utf8))) { error in
            XCTAssertEqual(error as? NotebookFlowError, .missingNextScreen(from: "goal", next: "missing"))
        }
    }

    func testValidationRejectsMissingNextScreen() throws {
        let json = """
        {
          "name": "BrokenFlow",
          "screens": [
            {
              "id": "welcome",
              "type": "text",
              "title": "Welcome",
              "next": "missing"
            }
          ]
        }
        """

        XCTAssertThrowsError(try NotebookFlowLoader().decode(Data(json.utf8))) { error in
            XCTAssertEqual(error as? NotebookFlowError, .missingNextScreen(from: "welcome", next: "missing"))
        }
    }

    func testAIGeneratorDecodesValidJSON() async throws {
        let generator = NotebookFlowAIGenerator(provider: MockLLMProvider(response: Self.generatedFlowJSON))

        let flow = try await generator.generateFlow(from: "Create onboarding for a study app.")

        XCTAssertEqual(flow.name, "GeneratedFlow")
        XCTAssertEqual(flow.screens.count, 3)
        XCTAssertEqual(flow.screens[1].type, .choice)
        XCTAssertEqual(flow.screens[1].options, ["Focus", "Review"])
    }

    func testAIGeneratorDecodesMarkdownWrappedJSON() async throws {
        let response = """
        ```json
        \(Self.generatedFlowJSON)
        ```
        """
        let generator = NotebookFlowAIGenerator(provider: MockLLMProvider(response: response))

        let flow = try await generator.generateFlow(from: "Create onboarding for a study app.")

        XCTAssertEqual(flow.name, "GeneratedFlow")
        XCTAssertEqual(flow.screens.last?.type, .completion)
    }

    func testAIGeneratorRejectsInvalidJSON() async {
        let generator = NotebookFlowAIGenerator(provider: MockLLMProvider(response: "This is not JSON."))

        await assertAIGeneratorError(.invalidJSON) {
            try await generator.generateFlow(from: "Create a flow.")
        }
    }

    func testAIGeneratorRejectsMissingRouteTarget() async {
        let generator = NotebookFlowAIGenerator(provider: MockLLMProvider(response: Self.generatedFlowWithMissingRouteJSON))

        await assertAIGeneratorError(.validationFailed) {
            try await generator.generateFlow(from: "Create a broken flow.")
        }
    }

    func testAIGeneratorRejectsEmptyProviderResponse() async {
        let generator = NotebookFlowAIGenerator(provider: MockLLMProvider(response: "   \n"))

        await assertAIGeneratorError(.emptyResponse) {
            try await generator.generateFlow(from: "Create a flow.")
        }
    }

    private func assertAIGeneratorError(
        _ expectedError: NotebookFlowAIError,
        operation: () async throws -> NotebookFlow
    ) async {
        do {
            _ = try await operation()
            XCTFail("Expected \(expectedError), but generation succeeded.")
        } catch let error as NotebookFlowAIError {
            XCTAssertEqual(error, expectedError)
        } catch {
            XCTFail("Expected \(expectedError), but received \(error).")
        }
    }

    private static let starterFlowData = Data(
        """
        {
          "name": "StarterFlow",
          "screens": [
            {
              "id": "welcome",
              "type": "text",
              "title": "Welcome",
              "subtitle": "Let's personalize your app",
              "next": "goal"
            },
            {
              "id": "goal",
              "type": "choice",
              "title": "What is your goal?",
              "options": ["Focus", "Fitness", "Learning"],
              "next": "name"
            },
            {
              "id": "name",
              "type": "input",
              "title": "What should we call you?",
              "next": "done"
            },
            {
              "id": "done",
              "type": "completion",
              "title": "You're ready",
              "subtitle": "Your setup is complete"
            }
          ]
        }
        """.utf8
    )

    private static let conditionalFlowData = Data(
        """
        {
          "name": "ConditionalFlow",
          "screens": [
            {
              "id": "welcome",
              "type": "text",
              "title": "Welcome",
              "next": "goal"
            },
            {
              "id": "goal",
              "type": "choice",
              "title": "What is your goal?",
              "options": ["Fitness", "Learning"],
              "next": {
                "Fitness": "fitness",
                "default": "learning"
              }
            },
            {
              "id": "fitness",
              "type": "text",
              "title": "Fitness setup",
              "next": "done"
            },
            {
              "id": "learning",
              "type": "text",
              "title": "Learning setup",
              "next": "done"
            },
            {
              "id": "done",
              "type": "completion",
              "title": "Done"
            }
          ]
        }
        """.utf8
    )

    private static let generatedFlowJSON = """
    {
      "name": "GeneratedFlow",
      "screens": [
        {
          "id": "welcome",
          "type": "text",
          "title": "Welcome",
          "next": "goal"
        },
        {
          "id": "goal",
          "type": "choice",
          "title": "What do you want to improve?",
          "options": ["Focus", "Review"],
          "next": "done"
        },
        {
          "id": "done",
          "type": "completion",
          "title": "You're ready"
        }
      ]
    }
    """

    private static let generatedFlowWithMissingRouteJSON = """
    {
      "name": "BrokenGeneratedFlow",
      "screens": [
        {
          "id": "goal",
          "type": "choice",
          "title": "Choose one",
          "options": ["A"],
          "next": {
            "A": "missing",
            "default": "done"
          }
        },
        {
          "id": "done",
          "type": "completion",
          "title": "Done"
        }
      ]
    }
    """
    // MARK: - Core ML, Foundation Models & Flow Agent Tests

    func testCoreMLDomainClassifierPredictsExpectedDomains() async throws {
        let classifier = OnDeviceFlowDomainClassifier()

        let learningPrediction = try await classifier.predict(
            text: "Create a 15-minute daily Python and SwiftUI study lesson plan."
        )
        XCTAssertEqual(learningPrediction.label, FlowDomain.learning.rawValue)
        let probSum = learningPrediction.probabilities.values.reduce(0, +)
        XCTAssertEqual(probSum, 1.0, accuracy: 0.001)

        let wellnessPrediction = try await classifier.predict(
            text: "Guided meditation, breathing, and workout recovery check-in."
        )
        XCTAssertEqual(wellnessPrediction.label, FlowDomain.wellness.rawValue)

        let surveyPrediction = try await classifier.predict(
            text: "Customer satisfaction and NPS feedback questionnaire."
        )
        XCTAssertEqual(surveyPrediction.label, FlowDomain.survey.rawValue)

        let quizPrediction = try await classifier.predict(
            text: "Swift concurrency trivia quiz and knowledge assessment."
        )
        XCTAssertEqual(quizPrediction.label, FlowDomain.quiz.rawValue)
    }

    func testCoreMLRouteResolverRoutesFreeformTextViaPredictor() async {
        let screen = FlowScreen(
            id: "freeform_goal",
            type: .input,
            title: "What do you want to work on?",
            next: "general_screen",
            routes: [
                "wellness": "wellness_screen",
                "learning": "learning_screen",
            ]
        )

        let resolver = CoreMLRouteResolver(
            predictor: OnDeviceFlowDomainClassifier(),
            minimumConfidence: 0.2
        )

        let target = await resolver.resolveNextScreenID(
            for: screen,
            answer: .text("Daily mindfulness meditation and sleep habit")
        )
        XCTAssertEqual(target, "wellness_screen")
    }

    func testCoreMLRunnerThrowsModelNotFoundForMissingBundleResource() {
        XCTAssertThrowsError(try NotebookFlowCoreMLRunner(modelName: "NonExistentClassifierModel")) { error in
            XCTAssertEqual(
                error as? NotebookFlowCoreMLError,
                .modelNotFound("NonExistentClassifierModel")
            )
        }
    }

    func testFoundationModelAvailabilityAndAdaptiveFallback() async throws {
        let availability = NotebookFlowFoundationModel.currentAvailability
        XCTAssertFalse(availability.statusDescription.isEmpty)

        let generator = NotebookFlowAIGenerator.adaptive(
            fallback: MockLLMProvider(response: Self.generatedFlowJSON)
        )
        let flow = try await generator.generateFlow(from: "Create onboarding for a focus app.")
        XCTAssertFalse(flow.screens.isEmpty)

        #if canImport(FoundationModels)
        if #available(iOS 26.0, macOS 26.0, *) {
            let blueprint = GenerableAgentPlanBlueprint(
                flowName: "BlueprintFlow",
                inferredIntent: "Onboard new learners",
                suggestedTone: "friendly",
                keyAssumptions: ["Short flow"],
                screens: [
                    GenerableFlowScreenBlueprint(
                        id: "goal",
                        type: "choice",
                        title: "Pick goal",
                        subtitle: nil,
                        options: ["Focus", "Study"],
                        placeholder: nil,
                        nextScreenID: "done",
                        conditionalRoutes: [
                            GenerableFlowRouteEntry(answerKey: "Study", targetScreenID: "done")
                        ],
                        required: true
                    ),
                    GenerableFlowScreenBlueprint(
                        id: "done",
                        type: "completion",
                        title: "Ready",
                        subtitle: nil,
                        options: [],
                        placeholder: nil,
                        nextScreenID: nil,
                        conditionalRoutes: [],
                        required: false
                    ),
                ]
            )
            let converted = blueprint.toNotebookFlow()
            try converted.validate()
            XCTAssertEqual(converted.name, "BlueprintFlow")
            XCTAssertEqual(converted.screens.count, 2)
        }
        #endif
    }

    func testFlowAgentInfersSignalsAndSynthesizesPersonalizedFlow() async throws {
        let agent = NotebookFlowAgent(preferAppleFoundationModels: false)
        let prompt = "I want a 15 minutes daily SwiftUI and Python learning plan for an intermediate developer named Deniz."

        let inference = try await agent.infer(from: prompt)
        XCTAssertEqual(inference.domain, .learning)
        XCTAssertEqual(inference.extractedContext["name"], "Deniz")
        XCTAssertEqual(inference.extractedContext["duration"], "15 min")
        XCTAssertEqual(inference.extractedContext["level"], "Intermediate")
        XCTAssertEqual(inference.recommendedTheme, .forest)

        let plan = try await agent.planFlow(for: prompt)
        try plan.flow.validate()
        XCTAssertEqual(plan.inference.extractedAnswers["level"], .choice("Intermediate"))
        XCTAssertTrue(plan.reasoningTrace.contains { $0.kind == .coreMLClassification })
        XCTAssertTrue(plan.reasoningTrace.contains { $0.kind == .toolCall })
        XCTAssertTrue(plan.reasoningTrace.contains { $0.kind == .validation })
    }

    func testFlowAgentSelfRepairsInvalidFirstLLMAttempt() async throws {
        let repairingProvider = SequencedLLMProvider(
            responses: [
                Self.generatedFlowWithMissingRouteJSON,
                Self.generatedFlowJSON,
            ]
        )
        let customTool = CustomContextAgentTool()
        let agent = NotebookFlowAgent(
            llmProvider: repairingProvider,
            tools: [customTool],
            preferAppleFoundationModels: false,
            maxRepairAttempts: 1
        )

        let plan = try await agent.planFlow(for: "Create a quick study onboarding flow.")
        try plan.flow.validate()
        XCTAssertEqual(plan.flow.name, "GeneratedFlow")
        XCTAssertTrue(plan.reasoningTrace.contains { $0.kind == .selfRepair })
        XCTAssertTrue(plan.reasoningTrace.contains { $0.title.contains("customContextTool") })
    }

    func testFlowAgentInfersPostCompletionOutcomeInsight() async throws {
        let agent = NotebookFlowAgent(preferAppleFoundationModels: false)
        let plan = try await agent.planFlow(
            for: "Create a customer satisfaction survey that branches when satisfaction is low."
        )

        let result = FlowResult(
            flowName: plan.flow.name,
            answers: [
                "satisfaction": .choice("Needs improvement"),
                "pain_points": .choices(["Onboarding clarity", "Performance"]),
            ]
        )

        let insight = await agent.inferOutcome(from: result, plan: plan)
        XCTAssertEqual(insight.predictedSegment, "At-Risk Detractor (High Priority)")
        XCTAssertFalse(insight.recommendedActions.isEmpty)
        XCTAssertTrue(insight.summary.contains("Onboarding clarity"))
    }
}

private struct MockLLMProvider: NotebookFlowLLMProvider {
    let response: String

    func generate(prompt: String) async throws -> String {
        response
    }
}

private actor AttemptCounter {
    private var index = 0
    func nextIndex() -> Int {
        defer { index += 1 }
        return index
    }
}

private struct SequencedLLMProvider: NotebookFlowLLMProvider {
    let responses: [String]
    private let counter = AttemptCounter()

    init(responses: [String]) {
        self.responses = responses
    }

    func generate(prompt: String) async throws -> String {
        let idx = await counter.nextIndex()
        return responses[min(idx, responses.count - 1)]
    }
}

private struct CustomContextAgentTool: NotebookFlowAgentTool {
    let name = "customContextTool"
    let description = "Supplies app-specific cohort metadata."

    func execute(query: String, domain: FlowDomain) async throws -> String {
        "Cohort: iOS & macOS developers"
    }
}
