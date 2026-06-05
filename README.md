# NotebookFlowKit

NotebookFlowKit is a lightweight Swift Package for rendering JSON-defined onboarding, survey, quiz, setup wizard, and learning flows as native SwiftUI screens.

Design a flow in Jupyter or Python, export it as JSON, add the JSON file to your app bundle, and render it without hardcoding every screen.

## Requirements

- Swift Package Manager
- iOS 16+
- macOS 13+
- SwiftUI
- No external dependencies

## Installation

Add NotebookFlowKit to your app in Xcode:

1. Open **File > Add Package Dependencies**.
2. Enter this repository URL.
3. Add the `NotebookFlowKit` library to your app target.

Or add it to `Package.swift`:

```swift
.package(url: "https://github.com/ChiefVenzox/NotebookFlowKit.git", from: "0.1.0")
```

```swift
.product(name: "NotebookFlowKit", package: "NotebookFlowKit")
```

## JSON Flow

Add a JSON file such as `starter_flow.json` to your app target:

```json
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
```

Supported screen types:

- `text`
- `choice`
- `multiChoice`
- `input`
- `completion`

Aliases such as `multi_choice`, `single_choice`, `text_input`, and `done` are also accepted.

## SwiftUI Usage

```swift
import SwiftUI
import NotebookFlowKit

struct OnboardingView: View {
    var body: some View {
        NotebookFlowView(fileName: "starter_flow") { result in
            print(result.answers)
        }
    }
}
```

You can also render an in-memory flow:

```swift
let flow = NotebookFlow(
    name: "StarterFlow",
    screens: [
        FlowScreen(id: "welcome", type: .text, title: "Welcome", next: "goal"),
        FlowScreen(id: "goal", type: .choice, title: "What is your goal?", options: ["Focus", "Learning"], next: "done"),
        FlowScreen(id: "done", type: .completion, title: "You're ready")
    ]
)

NotebookFlowView(flow: flow) { result in
    print(result.answers)
}
```

Collected answers are returned as `[String: FlowAnswer]`, keyed by screen ID:

```swift
switch result.answers["goal"] {
case .choice(let value):
    print(value)
case .choices(let values):
    print(values)
case .text(let value):
    print(value)
case nil:
    break
}
```

## Python/Jupyter Helper

Use `Python/notebook_flow.py` in a notebook or Python script:

```python
from notebook_flow import NotebookFlow

flow = NotebookFlow("StarterFlow")
flow.text("welcome", title="Welcome", subtitle="Let's personalize your app", next="goal")
flow.choice("goal", title="What is your goal?", options=["Focus", "Fitness", "Learning"], next="name")
flow.input("name", title="What should we call you?", next="done")
flow.completion("done", title="You're ready", subtitle="Your setup is complete")
flow.export("starter_flow.json")
```

## Validation

`NotebookFlowLoader` validates JSON before rendering:

- the flow must contain at least one screen
- screen IDs must be unique
- `next` values must point to existing screens
- choice and multi-choice screens must include options

## Examples

- `Examples/starter_flow.json`
- `Examples/DemoNotebookFlowView.swift`

## Tests

Run the package tests:

```bash
swift test
```

## Author

Created by [ChiefVenzox](https://github.com/ChiefVenzox).

Website: [www.hnmlabs.com](https://www.hnmlabs.com)
