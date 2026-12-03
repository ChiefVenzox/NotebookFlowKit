# Theming & Styling

`NotebookFlowTheme` lets you align `NotebookFlowView` with your app's visual identity on both iOS and macOS while keeping Dark Mode and Light Mode support automatic.

## Built-In Theme Presets

NotebookFlowKit includes four ready-to-use presets:

| Preset | Description |
| --- | --- |
| `.basic` | Default adaptive system background with standard system blue accent (`8pt` radius). |
| `.ocean` | Crisp ocean-blue accent and selection tint (`12pt` radius). |
| `.forest` | Calm forest-green accent suited for wellness, habit, and learning apps (`12pt` radius). |
| `.warm` | Warm terracotta accent with soft `14pt` rounded option cards. |

```swift
NotebookFlowView(fileName: "starter_flow", theme: .ocean) { result in
    print(result.answers)
}
```

## Customizing `NotebookFlowTheme`

Every property in `NotebookFlowTheme` has a sensible default, so you only need to specify the values you want to override:

```swift
import SwiftUI
import NotebookFlowKit

let customTheme = NotebookFlowTheme(
    accentColor: .indigo,
    optionBorderColor: .indigo.opacity(0.25),
    selectedOptionBackgroundColor: .indigo.opacity(0.14),
    cornerRadius: 14,
    spacing: 20
)

NotebookFlowView(
    fileName: "starter_flow",
    theme: customTheme,
    showsProgress: true
) { result in
    print(result.answers)
}
```

## All Theme Properties

| Property | Type | Default | Purpose |
| --- | --- | --- | --- |
| `backgroundColor` | `Color` | Platform window/system background | Fills the entire `NotebookFlowView` container. |
| `foregroundColor` | `Color` | `Color.primary` | Screen titles and unselected option text. |
| `secondaryForegroundColor` | `Color` | `Color.secondary` | Subtitles, step counters, and unselected option icons. |
| `accentColor` | `Color` | System-style blue | Primary **Continue/Done** button, progress bar, and selected option stroke/icon. |
| `optionBackgroundColor` | `Color` | Platform secondary control/system background | Fill color of unselected choice/multi-choice cards. |
| `optionBorderColor` | `Color` | `Color.gray.opacity(0.2)` | 1pt border stroke on unselected option cards. |
| `selectedOptionBackgroundColor` | `Color` | Accent blue at `12%` opacity | Fill color of selected option cards. |
| `selectedOptionForegroundColor` | `Color` | `Color.primary` | Text color of selected option cards. |
| `cornerRadius` | `CGFloat` | `8` | Corner radius of option cards. |
| `spacing` | `CGFloat` | `16` | Vertical spacing between sections on each screen. |
