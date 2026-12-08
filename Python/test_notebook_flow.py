import json
import tempfile
import unittest
from pathlib import Path

from notebook_flow import NotebookFlow, NotebookFlowValidationError


class NotebookFlowPythonTests(unittest.TestCase):
    def test_builds_and_exports_starter_flow(self) -> None:
        flow = (
            NotebookFlow("StarterFlow")
            .text("welcome", title="Welcome", subtitle="Hello", next="goal")
            .choice("goal", title="Goal?", options=["Focus", "Fitness"], next="name")
            .input("name", title="Name?", placeholder="Your name", next="done")
            .completion("done", title="Ready")
        )

        with tempfile.TemporaryDirectory() as tmp:
            out_path = Path(tmp) / "starter_flow.json"
            flow.export(out_path)
            loaded = json.loads(out_path.read_text(encoding="utf-8"))

        self.assertEqual(loaded["name"], "StarterFlow")
        self.assertEqual(len(loaded["screens"]), 4)
        self.assertIn("StarterFlow", flow._repr_markdown_())

    def test_supports_conditional_routes(self) -> None:
        flow = (
            NotebookFlow("Conditional")
            .choice(
                "goal",
                title="Pick one",
                options=["Fitness", "Learning"],
                next={"Fitness": "fit", "default": "learn"},
            )
            .text("fit", title="Fit", next="done")
            .text("learn", title="Learn", next="done")
            .completion("done", title="Done")
        )
        self.assertEqual(flow.validate(), flow)

    def test_rejects_empty_flow(self) -> None:
        with self.assertRaises(NotebookFlowValidationError):
            NotebookFlow("Empty").validate()

    def test_rejects_duplicate_ids(self) -> None:
        flow = (
            NotebookFlow("Dup")
            .text("s1", title="One", next="s1")
            .completion("s1", title="Two")
        )
        with self.assertRaises(NotebookFlowValidationError):
            flow.validate()

    def test_rejects_missing_route_target(self) -> None:
        flow = (
            NotebookFlow("Broken")
            .choice("goal", title="Goal", options=["A"], next={"A": "missing", "default": "done"})
            .completion("done", title="Done")
        )
        with self.assertRaises(NotebookFlowValidationError):
            flow.validate()

    def test_rejects_empty_choice_options(self) -> None:
        flow = NotebookFlow("NoOpts")
        flow.screens.append({"id": "c1", "type": "choice", "title": "Choose"})
        with self.assertRaises(NotebookFlowValidationError):
            flow.validate()


if __name__ == "__main__":
    unittest.main()
