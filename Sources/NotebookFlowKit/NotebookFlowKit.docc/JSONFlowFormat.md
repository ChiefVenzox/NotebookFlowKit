# JSON Flow Format

Author linear and branching flows using a concise, validated JSON structure.

## Overview

Every flow JSON file decodes into a ``NotebookFlow`` containing a `name` and an ordered `screens` array of ``FlowScreen`` objects. A formal JSON Schema is also provided at `Schema/notebook-flow.schema.json` in the repository for IDE autocomplete and validation.

```json
{
  "$schema": "../Schema/notebook-flow.schema.json",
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
      "next": "done"
    },
    {
      "id": "done",
      "type": "completion",
      "title": "You're ready"
    }
  ]
}
```

## Screen Properties

| Key | JSON Type | Required | Description |
| --- | --- | --- | --- |
| `id` | `string` | Yes | Unique identifier for the screen and key in ``FlowResult/answers``. |
| `type` | `string` | Yes | Screen presentation type (see ``FlowScreenType``). |
| `title` | `string` | Yes | Primary headline text. |
| `subtitle` | `string` | No | Supporting description shown below `title`. |
| `options` | `string[]` | For choice screens | Non-empty array of selectable options for `choice` and `multiChoice`. |
| `placeholder` | `string` | No | Hint text inside `input` fields. |
| `next` | `string` or `object` | No | Target screen `id` for linear navigation, or an answer-to-screen routing object. |
| `required` | `boolean` | No | Overrides whether an answer is mandatory (`true` by default for `choice`, `multiChoice`, `input`). |

## Supported Screen Types & Aliases

``FlowScreenType`` normalizes hyphens and casing automatically so notebooks and scripts feel natural:

| Canonical Type | Accepted Aliases | Default `required` |
| --- | --- | --- |
| `text` | — | `false` |
| `choice` | `single_choice`, `single-choice`, `singlechoice` | `true` |
| `multiChoice` | `multi_choice`, `multi-choice`, `multichoice`, `multi` | `true` |
| `input` | `text_input`, `text-input`, `textinput` | `true` |
| `completion` | `done` | `false` |

## Validation Rules

``NotebookFlowLoader`` calls ``NotebookFlow/validate()`` automatically whenever decoding JSON:

- At least one screen must exist (``NotebookFlowError/emptyFlow``).
- Every screen `id` must be unique (``NotebookFlowError/duplicateScreenID(_:)``).
- Every `choice` and `multiChoice` screen must provide at least one option (``NotebookFlowError/missingOptions(screenID:)``).
- Every `next` string and conditional route value must match an existing screen `id` (``NotebookFlowError/missingNextScreen(from:next:)``).
