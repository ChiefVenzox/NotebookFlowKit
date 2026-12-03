# Theming

NotebookFlowKit includes adaptive themes that work across Light Mode and Dark Mode on iOS and macOS.

## Built-In Presets

- `.basic` (default)
- `.ocean`
- `.forest`
- `.warm`

```swift
NotebookFlowView(fileName: "starter_flow", theme: .ocean) { result in
    print(result.answers)
}
```

## Custom Theme

Create a `NotebookFlowTheme` and pass it to `NotebookFlowView`:

```swift
let theme = NotebookFlowTheme(
    accentColor: .green,
    cornerRadius: 12,
    spacing: 18
)

NotebookFlowView(
    fileName: "starter_flow",
    theme: theme,
    onComplete: { result in
        print(result.answers)
    }
)
```

## Theme Properties

`NotebookFlowTheme` supports:

- `backgroundColor`
- `foregroundColor`
- `secondaryForegroundColor`
- `accentColor`
- `optionBackgroundColor`
- `optionBorderColor`
- `selectedOptionBackgroundColor`
- `selectedOptionForegroundColor`
- `cornerRadius`
- `spacing`
