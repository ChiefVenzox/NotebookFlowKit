# Testing Guide

NotebookFlowKit is designed so every flow—including complex conditional branches and AI-generated outputs—can be unit-tested in milliseconds without launching UI tests.

## Running the Test Suites

### Swift Package Tests (CLI)

```bash
swift test
```

### Swift Package Tests (Xcode)

Open `Package.swift` in Xcode and press **Command-U (`⌘U`)**.

### Python Helper Tests

```bash
python3 -m unittest discover -s Python -v
```

---

## Writing Flow Validation Tests for Your Own App's JSON Files

Add a quick unit test in your app's test target to guarantee no broken JSON flow ever ships to production:

```swift
import XCTest
import NotebookFlowKit

final class OnboardingFlowJSONTests: XCTestCase {
    func testAppOnboardingFlowIsValid() throws {
        let flow = try NotebookFlowLoader().load(named: "starter_flow", bundle: .main)
        XCTAssertFalse(flow.screens.isEmpty)
    }
}
```

## Headless Navigation & Branching Tests (`FlowStateManager`)

Drive `FlowStateManager` directly on `@MainActor` to verify user journeys and collected answers:

```swift
@MainActor
func testFitnessBranchCollectsExpectedAnswers() throws {
    let flow = try NotebookFlowLoader().load(named: "conditional_flow", bundle: .main)
    let manager = FlowStateManager(flow: flow)

    // Step 1: Welcome
    XCTAssertEqual(manager.currentScreen?.id, "welcome")
    _ = manager.advance()

    // Step 2: Select "Fitness"
    manager.selectChoice("Fitness", for: "goal")
    guard case .advanced(let branchedScreen) = manager.advance() else {
        return XCTFail("Expected navigation to advance")
    }
    XCTAssertEqual(branchedScreen.id, "fitness_setup")

    // Advance through remaining screens to completion
    _ = manager.advance()
    guard case .completed(let result) = manager.advance() else {
        return XCTFail("Expected completion event")
    }

    XCTAssertEqual(result.choice("goal"), "Fitness")
}
```

## Testing AI Flow Generation with a Mock Provider

```swift
struct StubProvider: NotebookFlowLLMProvider {
    let rawOutput: String
    func generate(prompt: String) async throws -> String { rawOutput }
}

func testAIProducesValidFlow() async throws {
    let stub = StubProvider(rawOutput: """
    {"name":"Test","screens":[{"id":"done","type":"completion","title":"Done"}]}
    """)
    let flow = try await NotebookFlowAIGenerator(provider: stub).generateFlow(from: "Minimal flow")
    XCTAssertEqual(flow.screens.count, 1)
}
```
