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

        XCTAssertEqual(manager.advance(), .advanced(to: flow.screens[1]))
        XCTAssertEqual(manager.currentScreen?.id, "goal")
        XCTAssertEqual(manager.progressFraction, 0.5, accuracy: 0.001)
        XCTAssertEqual(manager.advance(), .blocked)

        manager.selectChoice("Learning", for: "goal")
        XCTAssertEqual(manager.advance(), .advanced(to: flow.screens[2]))

        manager.setText("Ayla", for: "name")
        XCTAssertEqual(manager.advance(), .advanced(to: flow.screens[3]))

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
}

private struct MockLLMProvider: NotebookFlowLLMProvider {
    let response: String

    func generate(prompt: String) async throws -> String {
        response
    }
}
