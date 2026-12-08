# Python & Jupyter Helper

[`Python/notebook_flow.py`](../Python/notebook_flow.py) provides a zero-dependency fluent builder for authoring, previewing, validating, and exporting flows directly from Python scripts or Jupyter notebooks.

You can also open the interactive starter notebook at [`Examples/notebook_flow_quickstart.ipynb`](../Examples/notebook_flow_quickstart.ipynb).

---

## Quick Start

```python
from notebook_flow import NotebookFlow

flow = (
    NotebookFlow("StarterFlow")
    .text(
        "welcome",
        title="Welcome",
        subtitle="Let's personalize your app",
        next="goal",
    )
    .choice(
        "goal",
        title="What is your goal?",
        options=["Focus", "Fitness", "Learning"],
        next={
            "Fitness": "fitness_setup",
            "default": "name",
        },
    )
    .text(
        "fitness_setup",
        title="Movement Reminders",
        subtitle="We'll keep your energy up throughout the day.",
        next="name",
    )
    .input(
        "name",
        title="What should we call you?",
        placeholder="Your name",
        next="done",
    )
    .completion(
        "done",
        title="You're ready",
        subtitle="Your setup is complete",
    )
)

# Validate before exporting (catches duplicate IDs or broken routes right in Python!)
flow.validate()

# Write formatted UTF-8 JSON directly to your Xcode target folder
flow.export("starter_flow.json")
```

---

## Rich Preview Inside Jupyter Notebooks

`NotebookFlow` implements `_repr_markdown_()`. Evaluating `flow` as the final expression of any Jupyter cell renders an automatic summary table of every screen, type, and route:

```python
flow
```

---

## Complete Python Method Reference

| Method | Signature | Description |
| --- | --- | --- |
| `NotebookFlow` | `NotebookFlow(name: str)` | Creates a new flow builder with the given flow name. |
| `.text` | `text(id, title, subtitle=None, next=None)` | Appends an informational text screen and returns `self`. |
| `.choice` | `choice(id, title, options, subtitle=None, next=None, required=True)` | Appends a single-select screen and returns `self`. |
| `.multi_choice` | `multi_choice(id, title, options, subtitle=None, next=None, required=True)` | Appends a multi-select checklist screen and returns `self`. |
| `.input` | `input(id, title, subtitle=None, placeholder=None, next=None, required=True)` | Appends a text-input screen and returns `self`. |
| `.completion` | `completion(id, title, subtitle=None)` | Appends a terminal completion screen and returns `self`. |
| `.validate` | `validate() -> NotebookFlow` | Enforces the same validation rules as Swift's `NotebookFlow.validate()`, raising `NotebookFlowValidationError` if invalid. |
| `.to_dict` | `to_dict() -> dict[str, Any]` | Returns a JSON-serializable Python dictionary. |
| `.to_json` | `to_json(indent=2, validate=True) -> str` | Returns a formatted JSON string. |
| `.export` | `export(path, validate=True) -> Path` | Validates and writes UTF-8 JSON to `path` (creating parent directories if needed). |
