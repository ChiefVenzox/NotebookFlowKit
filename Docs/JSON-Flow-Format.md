# JSON Flow Format & Schema Reference

A NotebookFlowKit JSON document defines a `name` and an ordered `screens` array. Navigation starts at the first screen in `screens` and follows `next` links until reaching a `completion` screen (or a screen with no `next` target).

## Complete Example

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
      "next": {
        "Fitness": "fitness_tip",
        "default": "name"
      }
    },
    {
      "id": "fitness_tip",
      "type": "text",
      "title": "Daily Movement",
      "subtitle": "We'll schedule short active breaks throughout your day.",
      "next": "name"
    },
    {
      "id": "name",
      "type": "input",
      "title": "What should we call you?",
      "placeholder": "Your name",
      "required": true,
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

---

## Top-Level Fields

| Field | Type | Required | Description |
| --- | --- | --- | --- |
| `$schema` | `string` | No | Optional JSON Schema reference for editor autocomplete and validation. Ignored safely at runtime. |
| `name` | `string` | Yes | Flow name returned in `FlowResult.flowName`. |
| `screens` | `FlowScreen[]` | Yes | Non-empty ordered list of screen objects. |

## Screen Fields (`FlowScreen`)

| Field | Type | Required | Default | Description |
| --- | --- | --- | --- | --- |
| `id` | `string` | Yes | — | Unique screen identifier within the flow. Also used as the answer key in `FlowResult.answers`. |
| `type` | `string` | Yes | — | Presentation and input type (`text`, `choice`, `multiChoice`, `input`, `completion`, or an accepted alias). |
| `title` | `string` | Yes | — | Main headline displayed on the screen. |
| `subtitle` | `string` | No | `nil` | Secondary descriptive copy beneath `title`. |
| `options` | `string[]` | Yes for `choice` / `multiChoice` | `[]` | Selectable option strings. Must contain at least one element on `choice` and `multiChoice` screens. |
| `placeholder` | `string` | No | `"Enter text"` | Hint string shown inside `input` text fields when empty. |
| `next` | `string` or `object` | No | `nil` | Next screen ID string for linear navigation, or a `{ "Answer": "target_id", "default": "fallback_id" }` map for conditional branching. |
| `required` | `boolean` | No | Type-dependent | When `true`, the **Continue** button stays disabled until a valid answer is provided. Defaults to `true` for `choice`, `multiChoice`, and `input`, and `false` for `text` and `completion`. |

---

## Screen Types & Accepted Aliases

NotebookFlowKit normalizes casing and hyphens (`-` → `_`) so JSON authored from Python or by hand is forgiving:

| Canonical Type | Accepted JSON Aliases | Collected `FlowAnswer` | Default `required` |
| --- | --- | --- | --- |
| `text` | `"text"` | None | `false` |
| `choice` | `"choice"`, `"single_choice"`, `"single-choice"`, `"singlechoice"` | `.choice(String)` | `true` |
| `multiChoice` | `"multiChoice"`, `"multi_choice"`, `"multi-choice"`, `"multichoice"`, `"multi"` | `.choices([String])` | `true` |
| `input` | `"input"`, `"text_input"`, `"text-input"`, `"textinput"` | `.text(String)` | `true` |
| `completion` | `"completion"`, `"done"` | None (emits `FlowResult`) | `false` |

---

## IDE Autocomplete with JSON Schema

The repository ships a Draft 2020-12 JSON Schema at [`Schema/notebook-flow.schema.json`](../Schema/notebook-flow.schema.json).

Add `"$schema"` at the top of any flow JSON file to get instant key completion, type checking, and hover documentation in VS Code, Cursor, PyCharm, JetBrains Fleet, and schema-aware JSON editors:

```json
{
  "$schema": "https://raw.githubusercontent.com/ChiefVenzox/NotebookFlowKit/main/Schema/notebook-flow.schema.json",
  "name": "MyFlow",
  "screens": []
}
```

---

## Runtime Validation Rules

`NotebookFlowLoader` automatically invokes `flow.validate()` before any flow is rendered:

1. **Non-empty flow**: `screens` must contain at least 1 screen (`NotebookFlowError.emptyFlow`).
2. **Unique IDs**: No two screens may share the same `id` (`NotebookFlowError.duplicateScreenID`).
3. **Non-empty options**: Every `choice` and `multiChoice` screen must provide at least 1 option (`NotebookFlowError.missingOptions`).
4. **Valid route targets**: Every `next` string and every value in a conditional `next` route dictionary must match an existing screen `id` (`NotebookFlowError.missingNextScreen`).
