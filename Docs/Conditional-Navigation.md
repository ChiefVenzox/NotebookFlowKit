# Conditional Navigation & Branching

NotebookFlowKit supports both linear sequences and answer-driven branching graphs within the same `"next"` property.

## Linear Navigation

Set `"next"` to the target screen's `"id"` string:

```json
{
  "id": "welcome",
  "type": "text",
  "title": "Welcome",
  "next": "goal"
}
```

## Conditional Branching (`choice`)

Set `"next"` to an object mapping answer values to screen IDs, using `"default"` as the fallback when an answer has no explicit entry:

```json
{
  "id": "goal",
  "type": "choice",
  "title": "What is your goal?",
  "options": ["Focus", "Fitness", "Learning"],
  "next": {
    "Fitness": "fitness_setup",
    "Learning": "learning_setup",
    "default": "focus_setup"
  }
}
```

- Selecting `"Fitness"` advances to `"fitness_setup"`.
- Selecting `"Learning"` advances to `"learning_setup"`.
- Selecting `"Focus"` matches `"default"` and advances to `"focus_setup"`.

## Conditional Branching (`multiChoice`)

On `multiChoice` screens, selections are stored in the order the user tapped them. `FlowScreen.nextScreenID(for:)` checks selected options in order and follows the **first selected option** that appears in `"next"`, falling back to `"default"`:

```json
{
  "id": "topics",
  "type": "multiChoice",
  "title": "Pick topics",
  "options": ["SwiftUI", "Python", "Design"],
  "next": {
    "SwiftUI": "swiftui_path",
    "Python": "python_path",
    "default": "general_path"
  }
}
```

## Conditional Branching (`input`)

`input` screens match exact entered text against route keys (useful for beta invite codes or coupon unlock steps):

```json
{
  "id": "access_code",
  "type": "input",
  "title": "Enter invite code (optional)",
  "required": false,
  "next": {
    "VIP2026": "vip_perks",
    "default": "standard_setup"
  }
}
```

## Constructing Conditional Routes in Swift

When building flows in Swift code, pass `routes` for specific branches and `next` as the fallback target:

```swift
FlowScreen(
    id: "goal",
    type: .choice,
    title: "What is your goal?",
    options: ["Focus", "Fitness", "Learning"],
    next: "focus_setup",
    routes: [
        "Fitness": "fitness_setup",
        "Learning": "learning_setup"
    ]
)
```

## Back Navigation & History

`FlowStateManager` tracks the exact sequence of visited screens in `visitedScreenIDs`:

- Tapping **Back** pops the last visited screen from the history stack rather than stepping blindly by array index.
- Previously selected answers remain intact so the user can change their choice and explore another branch.
- Calling `manager.reset()` clears history and answers and returns to the first screen.
