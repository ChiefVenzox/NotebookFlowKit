import json
from pathlib import Path


class NotebookFlow:
    def __init__(self, name):
        self.name = name
        self.screens = []

    def text(self, id, title, subtitle=None, next=None):
        self._append_screen(
            id=id,
            type="text",
            title=title,
            subtitle=subtitle,
            next=next,
        )
        return self

    def choice(self, id, title, options, subtitle=None, next=None, required=True):
        self._append_screen(
            id=id,
            type="choice",
            title=title,
            subtitle=subtitle,
            options=list(options),
            next=next,
            required=required,
        )
        return self

    def multi_choice(self, id, title, options, subtitle=None, next=None, required=True):
        self._append_screen(
            id=id,
            type="multiChoice",
            title=title,
            subtitle=subtitle,
            options=list(options),
            next=next,
            required=required,
        )
        return self

    def input(self, id, title, subtitle=None, placeholder=None, next=None, required=True):
        self._append_screen(
            id=id,
            type="input",
            title=title,
            subtitle=subtitle,
            placeholder=placeholder,
            next=next,
            required=required,
        )
        return self

    def completion(self, id, title, subtitle=None):
        self._append_screen(
            id=id,
            type="completion",
            title=title,
            subtitle=subtitle,
        )
        return self

    def to_dict(self):
        return {
            "name": self.name,
            "screens": self.screens,
        }

    def export(self, path):
        output_path = Path(path)
        output_path.parent.mkdir(parents=True, exist_ok=True)
        output_path.write_text(
            json.dumps(self.to_dict(), indent=2, ensure_ascii=False) + "\n",
            encoding="utf-8",
        )
        return output_path

    def _append_screen(self, **screen):
        cleaned = {
            key: value
            for key, value in screen.items()
            if value is not None and value != []
        }
        self.screens.append(cleaned)


if __name__ == "__main__":
    flow = NotebookFlow("StarterFlow")
    flow.text("welcome", title="Welcome", subtitle="Let's personalize your app", next="goal")
    flow.choice("goal", title="What is your goal?", options=["Focus", "Fitness", "Learning"], next="name")
    flow.input("name", title="What should we call you?", placeholder="Your name", next="done")
    flow.completion("done", title="You're ready", subtitle="Your setup is complete")
    flow.export("starter_flow.json")
