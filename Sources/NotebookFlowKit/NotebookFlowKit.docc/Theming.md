# Customizing Themes

Style colors, option cards, corner radii, and spacing with ``NotebookFlowTheme``.

## Overview

`NotebookFlowKit` ships with adaptive system colors by default (``NotebookFlowTheme/basic``) plus ready-to-use presets and full per-property customization.

## Built-In Theme Presets

Pass any preset directly to ``NotebookFlowView``:

- ``NotebookFlowTheme/basic`` — Native system background and accent blue.
- ``NotebookFlowTheme/ocean`` — Crisp ocean blue with 12pt rounded cards.
- ``NotebookFlowTheme/forest`` — Calm forest green suited for wellness and learning flows.
- ``NotebookFlowTheme/warm`` — Terracotta accent with soft 14pt rounded corners.

```swift
NotebookFlowView(fileName: "starter_flow", theme: .forest) { result in
    print(result.answers)
}
```

## Creating a Branded Theme

Override only the properties you want to customize—all other properties retain adaptive defaults for Dark Mode and Light Mode:

```swift
let brandTheme = NotebookFlowTheme(
    accentColor: .purple,
    optionBorderColor: .purple.opacity(0.25),
    selectedOptionBackgroundColor: .purple.opacity(0.14),
    cornerRadius: 14,
    spacing: 20
)

NotebookFlowView(
    fileName: "starter_flow",
    theme: brandTheme,
    showsProgress: true
) { result in
    print(result.answers)
}
```
