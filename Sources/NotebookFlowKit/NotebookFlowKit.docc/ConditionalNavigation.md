# Conditional Navigation & Branching

Route users along personalized screen paths based on their answers.

## Overview

In `NotebookFlowKit`, the `next` field of any ``FlowScreen`` can be either a single screen ID string (linear routing) or a JSON object mapping specific answers to destination screen IDs (conditional branching).

## Single-Choice Branching

Match exact option titles and provide `"default"` as a fallback route:

```json
{
  "id": "goal",
  "type": "choice",
  "title": "What is your main goal?",
  "options": ["Focus", "Fitness", "Learning"],
  "next": {
    "Fitness": "fitness_setup",
    "Learning": "learning_setup",
    "default": "focus_setup"
  }
}
```

## Multi-Choice Branching

For `multiChoice` screens, options are recorded in the order the user selected them. ``FlowScreen/nextScreenID(for:)`` evaluates selected options in order and follows the first matching route key, falling back to `"default"`:

```json
{
  "id": "topics",
  "type": "multiChoice",
  "title": "Select topics to explore",
  "options": ["SwiftUI", "Python", "Design"],
  "next": {
    "SwiftUI": "swiftui_track",
    "Python": "python_track",
    "default": "general_track"
  }
}
```

## Text Input Branching

`input` screens match exact entered text against route keys (useful for invite codes or role keys) and fall back to `"default"`:

```json
{
  "id": "invite_code",
  "type": "input",
  "title": "Have an invite code?",
  "required": false,
  "next": {
    "PRO2026": "pro_welcome",
    "default": "standard_welcome"
  }
}
```

## Back-Stack Behavior

``FlowStateManager`` records the exact history of visited screen IDs (exposed via ``FlowStateManager/visitedScreenIDs``). Tapping **Back** always returns to the exact screen the user came from while keeping their previously entered answers intact so they can change an answer and take a different branch.
