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

        XCTAssertEqual(manager.advance(), .advanced(to: flow.screens[1]))
        XCTAssertEqual(manager.currentScreen?.id, "goal")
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
}
