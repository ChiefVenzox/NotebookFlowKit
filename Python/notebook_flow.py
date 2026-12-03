"""Fluent Python & Jupyter helper for authoring and validating NotebookFlowKit JSON flows."""

from __future__ import annotations

import json
from pathlib import Path
from typing import Any, Iterable, Mapping, Union

NextRoute = Union[str, Mapping[str, str], None]


class NotebookFlowValidationError(ValueError):
    """Raised when a NotebookFlow definition fails structural validation."""


class NotebookFlow:
    """Builder for NotebookFlowKit JSON flows.

    Example:
        >>> flow = (
        ...     NotebookFlow("StarterFlow")
        ...     .text("welcome", title="Welcome", next="goal")
        ...     .choice("goal", title="Pick a goal", options=["Focus", "Learning"], next="done")
        ...     .completion("done", title="You're ready")
        ... )
        >>> flow.validate()
    """

    def __init__(self, name: str) -> None:
        self.name: str = name
        self.screens: list[dict[str, Any]] = []

    def text(
        self,
        id: str,
        title: str,
        subtitle: str | None = None,
        next: NextRoute = None,
    ) -> NotebookFlow:
        """Appends an informational text screen."""
        self._append_screen(
            id=id,
            type="text",
            title=title,
            subtitle=subtitle,
            next=dict(next) if isinstance(next, Mapping) else next,
        )
        return self

    def choice(
        self,
        id: str,
        title: str,
        options: Iterable[str],
        subtitle: str | None = None,
        next: NextRoute = None,
        required: bool = True,
    ) -> NotebookFlow:
        """Appends a single-selection choice screen."""
        self._append_screen(
            id=id,
            type="choice",
            title=title,
            subtitle=subtitle,
            options=list(options),
            next=dict(next) if isinstance(next, Mapping) else next,
            required=required,
        )
        return self

    def multi_choice(
        self,
        id: str,
        title: str,
        options: Iterable[str],
        subtitle: str | None = None,
        next: NextRoute = None,
        required: bool = True,
    ) -> NotebookFlow:
        """Appends a multi-selection checklist screen."""
        self._append_screen(
            id=id,
            type="multiChoice",
            title=title,
            subtitle=subtitle,
            options=list(options),
            next=dict(next) if isinstance(next, Mapping) else next,
            required=required,
        )
        return self

    def input(
        self,
        id: str,
        title: str,
        subtitle: str | None = None,
        placeholder: str | None = None,
        next: NextRoute = None,
        required: bool = True,
    ) -> NotebookFlow:
        """Appends a freeform text-input screen."""
        self._append_screen(
            id=id,
            type="input",
            title=title,
            subtitle=subtitle,
            placeholder=placeholder,
            next=dict(next) if isinstance(next, Mapping) else next,
            required=required,
        )
        return self

    def completion(
        self,
        id: str,
        title: str,
        subtitle: str | None = None,
    ) -> NotebookFlow:
        """Appends a terminal completion screen."""
        self._append_screen(
            id=id,
            type="completion",
            title=title,
            subtitle=subtitle,
        )
        return self

    def validate(self) -> NotebookFlow:
        """Validates screen IDs, choice options, and routing targets.

        Matches the exact rules enforced by Swift's ``NotebookFlow.validate()``.
        """
        if not self.screens:
            raise NotebookFlowValidationError(
                "A notebook flow must contain at least one screen."
            )

        ids: set[str] = set()
        for screen in self.screens:
            screen_id = screen.get("id", "")
            if not screen_id:
                raise NotebookFlowValidationError("Every screen must have a non-empty 'id'.")
            if screen_id in ids:
                raise NotebookFlowValidationError(
                    f"The flow contains more than one screen with id '{screen_id}'."
                )
            ids.add(screen_id)

            screen_type = screen.get("type")
            if screen_type in {"choice", "multiChoice"}:
                options = screen.get("options") or []
                if not options:
                    raise NotebookFlowValidationError(
                        f"Screen '{screen_id}' requires at least one option."
                    )

        for screen in self.screens:
            screen_id = screen["id"]
            next_value = screen.get("next")
            if isinstance(next_value, str):
                if next_value not in ids:
                    raise NotebookFlowValidationError(
                        f"Screen '{screen_id}' points to missing next screen '{next_value}'."
                    )
            elif isinstance(next_value, Mapping):
                for target in next_value.values():
                    if target not in ids:
                        raise NotebookFlowValidationError(
                            f"Screen '{screen_id}' points to missing next screen '{target}'."
                        )

        return self

    def to_dict(self) -> dict[str, Any]:
        """Returns a JSON-serializable dictionary representation of the flow."""
        return {
            "name": self.name,
            "screens": self.screens,
        }

    def to_json(self, indent: int = 2, validate: bool = True) -> str:
        """Serializes the flow to a formatted JSON string."""
        if validate:
            self.validate()
        return json.dumps(self.to_dict(), indent=indent, ensure_ascii=False)

    def export(self, path: str | Path, validate: bool = True) -> Path:
        """Validates and writes the flow JSON to ``path``."""
        if validate:
            self.validate()
        output_path = Path(path)
        output_path.parent.mkdir(parents=True, exist_ok=True)
        output_path.write_text(
            self.to_json(indent=2, validate=False) + "\n",
            encoding="utf-8",
        )
        return output_path

    def _repr_markdown_(self) -> str:
        """Renders a rich summary table automatically inside Jupyter notebooks."""
        lines = [
            f"### NotebookFlow: `{self.name}` ({len(self.screens)} screens)",
            "",
            "| # | ID | Type | Title | Next / Routes |",
            "| --- | --- | --- | --- | --- |",
        ]
        for idx, screen in enumerate(self.screens, start=1):
            next_val = screen.get("next", "—")
            if isinstance(next_val, Mapping):
                next_repr = ", ".join(f"`{k}` → `{v}`" for k, v in next_val.items())
            elif isinstance(next_val, str):
                next_repr = f"`{next_val}`"
            else:
                next_repr = "*(terminal)*"
            lines.append(
                f"| {idx} | `{screen['id']}` | `{screen['type']}` | {screen['title']} | {next_repr} |"
            )
        return "\n".join(lines)

    def _append_screen(self, **screen: Any) -> None:
        cleaned = {
            key: value
            for key, value in screen.items()
            if value is not None and value != []
        }
        self.screens.append(cleaned)


if __name__ == "__main__":
    starter = (
        NotebookFlow("StarterFlow")
        .text("welcome", title="Welcome", subtitle="Let's personalize your app", next="goal")
        .choice("goal", title="What is your goal?", options=["Focus", "Fitness", "Learning"], next="name")
        .input("name", title="What should we call you?", placeholder="Your name", next="done")
        .completion("done", title="You're ready", subtitle="Your setup is complete")
    )
    starter.export("starter_flow.json")
