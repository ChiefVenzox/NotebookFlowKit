# Troubleshooting & FAQ

Solutions to the most common questions when working with `NotebookFlowKit` in Xcode, SwiftUI, and Python.

---

## Xcode & Bundle Loading

### 1. Why does my app show `Unable to load flow — Could not find flow JSON file '...'`?

`NotebookFlowView(fileName:)` looks up your JSON file inside `Bundle.main` by default. Check these three items in Xcode:

1. **Target Membership**: Click your `.json` file in Xcode's Project Navigator, open the **File Inspector** (`⌥⌘1`), and verify the checkbox next to your app target under **Target Membership** is checked.
2. **Copy Bundle Resources**: Open your project settings → select your app target → **Build Phases** → expand **Copy Bundle Resources**, and verify your `.json` file is listed.
3. **Swift Package Modules**: If your `.json` file lives inside a Swift Package target instead of the app target, declare `resources: [.process("Resources")]` in `Package.swift` and pass `bundle: .module`:
   ```swift
   NotebookFlowView(fileName: "starter_flow", bundle: .module) { result in ... }
   ```

### 2. Adding the package in Xcode fails with "No tagged versions found"—what should I choose?

If you add `https://github.com/ChiefVenzox/NotebookFlowKit.git` in **File > Add Package Dependencies…** before a semantic version tag is published on your fork or repository, change **Dependency Rule** from *Up to Next Major Version* to **Branch** and enter `main` (or `.package(url: "...", branch: "main")` in `Package.swift`).

### 3. Does `Demo/NotebookFlowDemo.xcodeproj` require an Apple Developer account to run?

No! For **iPhone/iPad Simulator** and **My Mac**, the demo project uses ad-hoc local signing (`Sign to Run Locally`). Open `Demo/NotebookFlowDemo.xcodeproj` and press **`⌘R`** immediately. You only need to select a Development Team under **Signing & Capabilities** if installing onto a physical iPhone or iPad.

### 4. How do I read documentation offline inside Xcode?

- Press **`⌃⇧⌘D`** (**Product > Build Documentation**) in Xcode to open the full `NotebookFlowKit` DocC documentation catalog.
- **Option-click (`⌥`-click)** any symbol in your Swift editor for inline Quick Help.

---

## Flow Authoring & Navigation

### 5. Why is the "Continue" button disabled on my screen?

By default, interactive screens (`choice`, `multiChoice`, and `input`) set `required: true`:

- On `choice` screens, the user must pick an option.
- On `multiChoice` screens, the user must select at least one option.
- On `input` screens, the user must type at least one non-whitespace character.

To make any screen optional (skippable), add `"required": false` in JSON:

```json
{
  "id": "nickname",
  "type": "input",
  "title": "Nickname (optional)",
  "required": false,
  "next": "done"
}
```

### 6. What happens if I don't include a `"completion"` screen?

If a screen has no `"next"` target (or its `"next"` resolves to `nil`), tapping **Continue** completes the flow and invokes `onComplete(FlowResult)`. However, ending flows with an explicit `"type": "completion"` screen is recommended so the primary button displays **Done ✓** and gives users clear closure.

### 7. Why did `NotebookFlowLoader` throw `missingNextScreen`?

Screen IDs are **case-sensitive**. Verify that every `"next"` string—and every target screen ID inside conditional `"next": { ... }` objects—matches an exact `"id"` present in `"screens"`.

### 8. How do I restart a flow or switch to a different flow at runtime?

- If passing an in-memory `NotebookFlow` via `NotebookFlowView(flow: activeFlow)`, assigning a new `NotebookFlow` to `activeFlow` automatically reloads and resets the view to screen 1.
- To force-restart the *same* flow from scratch (for example, a "Start Over" button), attach a `.id(restartToken)` modifier to `NotebookFlowView` and assign `restartToken = UUID()`, or call `manager.reset()` when driving `FlowStateManager` directly.

### 9. Can I save `FlowResult` to `UserDefaults` or send it to my backend?

Yes! `FlowResult` and `FlowAnswer` both conform to `Codable`:

```swift
let jsonData = try JSONEncoder().encode(result)
let restored = try JSONDecoder().decode(FlowResult.self, from: jsonData)
```
