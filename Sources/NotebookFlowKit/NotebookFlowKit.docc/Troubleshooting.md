# Troubleshooting & Common Questions

Quickly diagnose JSON loading, Xcode bundle membership, and validation errors.

## Overview

`NotebookFlowKit` validates flows eagerly so broken screen links or missing bundle files surface immediately with clear error messages rather than failing mid-flow.

## "Could not find flow JSON file"

If ``NotebookFlowView`` displays **Unable to load flow — Could not find flow JSON file '...'**:

1. **Check Target Membership in Xcode**: Select your `.json` file in the Project Navigator, open the **File Inspector** (`⌥⌘1`), and confirm your app target is checked under **Target Membership**.
2. **Verify Copy Bundle Resources**: In your target's **Build Phases > Copy Bundle Resources**, confirm the `.json` file is listed.
3. **Swift Package Targets**: If the `.json` file lives inside a Swift Package target rather than the main app target, declare `resources: [.process("Resources")]` in `Package.swift` and pass `bundle: .module` to ``NotebookFlowView``.

## "Screen '...' points to missing next screen '...'"

``NotebookFlowError/missingNextScreen(from:next:)`` means a `"next"` string or a conditional route value references a screen `id` that does not exist in `"screens"`. Check spelling and capitalization—screen IDs are case-sensitive.

## Why is the "Continue" button disabled?

By default, `choice`, `multiChoice`, and `input` screens set `required` to `true`:

- `choice` requires a selected option.
- `multiChoice` requires at least one selected option.
- `input` requires at least one non-whitespace character.

To make a question optional so users can skip it, set `"required": false` on that screen in JSON or `required: false` in ``FlowScreen/init(id:type:title:subtitle:options:placeholder:next:routes:required:)``.

## Building Documentation in Xcode

Open either `Package.swift` or `Demo/NotebookFlowDemo.xcodeproj` in Xcode and choose **Product > Build Documentation** (`⌃⇧⌘D`) to view the full `NotebookFlowKit` documentation catalog offline.
