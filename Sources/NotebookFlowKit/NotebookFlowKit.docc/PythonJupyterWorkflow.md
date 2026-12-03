# Authoring Flows in Python & Jupyter

Prototype, validate, and export SwiftUI flows directly from Python scripts or Jupyter notebooks.

## Overview

`Python/notebook_flow.py` provides a fluent, zero-dependency Python builder that mirrors the Swift ``NotebookFlow`` model, validates screen IDs and conditional routes before saving, and exports clean UTF-8 JSON ready for Xcode.

## Fluent Builder Example

```python
from notebook_flow import NotebookFlow

flow = (
    NotebookFlow("LanguageOnboarding")
    .text(
        "welcome",
        title="Welcome!",
        subtitle="Let's tailor your daily practice.",
        next="level",
    )
    .choice(
        "level",
        title="What is your current level?",
        options=["Beginner", "Intermediate", "Advanced"],
        next={
            "Beginner": "basics_intro",
            "default": "goal_minutes",
        },
    )
    .text(
        "basics_intro",
        title="We'll start from the fundamentals",
        subtitle="Short 5-minute interactive lessons.",
        next="goal_minutes",
    )
    .choice(
        "goal_minutes",
        title="Daily study target",
        options=["5 min", "15 min", "30 min"],
        next="done",
    )
    .completion("done", title="Ready to learn!")
)

flow.validate()
flow.export("language_onboarding.json")
```

## Exporting to Your Xcode Target

Save the exported `.json` file into your Xcode app target's folder (for example, `Flows/language_onboarding.json`) and render it in SwiftUI:

```swift
NotebookFlowView(fileName: "language_onboarding") { result in
    print(result.answers)
}
```
