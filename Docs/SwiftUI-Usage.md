# SwiftUI Usage & Integration Recipes

`NotebookFlowView` is a standard SwiftUI `View` that fits naturally into sheets, full-screen covers, `NavigationStack`, tabs, or macOS windows.

## 1. Loading From Your App Bundle

```swift
import SwiftUI
import NotebookFlowKit

struct OnboardingView: View {
    var body: some View {
        NotebookFlowView(fileName: "starter_flow") { result in
            print("Completed \(result.flowName):", result.answers)
        }
    }
}
```

## 2. Presenting Onboarding Only Once (`@AppStorage`)

Gate first-launch onboarding cleanly with `@AppStorage`:

```swift
import SwiftUI
import NotebookFlowKit

struct AppRootView: View {
    @AppStorage("didFinishOnboarding") private var didFinishOnboarding = false
    @AppStorage("userName") private var userName = ""
    @AppStorage("primaryGoal") private var primaryGoal = ""

    var body: some View {
        HomeDashboardView(userName: userName, goal: primaryGoal)
            .sheet(isPresented: Binding(
                get: { !didFinishOnboarding },
                set: { if !$0 { didFinishOnboarding = true } }
            )) {
                NotebookFlowView(fileName: "starter_flow", theme: .ocean) { result in
                    userName = result.text("name") ?? ""
                    primaryGoal = result.choice("goal") ?? ""
                    didFinishOnboarding = true
                }
                .interactiveDismissDisabled()
            }
    }
}
```

> On iOS, you can swap `.sheet(...)` for `.fullScreenCover(...)` when you want a dedicated full-screen onboarding experience.

## 3. Loading From a Swift Package Module (`Bundle.module`)

If your JSON flow files live inside a feature Swift Package target (`Resources/`):

```swift
// In your feature's Package.swift target:
// resources: [.process("Resources")]

NotebookFlowView(
    fileName: "starter_flow",
    bundle: .module,
    theme: .forest,
    showsProgress: true
) { result in
    print(result.answers)
}
```

## 4. Constructing or Switching Flows Dynamically in Swift

You can construct `NotebookFlow` values directly in Swift—or update a `@State` property dynamically (for example, after downloading JSON from your backend or generating a flow with `NotebookFlowAIGenerator`). When `flow` changes, `NotebookFlowView` automatically resets and presents the new flow:

```swift
struct DynamicFlowContainer: View {
    @State private var activeFlow = NotebookFlow(
        name: "QuickCheck",
        screens: [
            FlowScreen(id: "mood", type: .choice, title: "How is your energy today?", options: ["High", "Steady", "Low"], next: "done"),
            FlowScreen(id: "done", type: .completion, title: "Logged!")
        ]
    )

    var body: some View {
        NotebookFlowView(flow: activeFlow, showsProgress: false) { result in
            print("Energy:", result.choice("mood") ?? "Unknown")
        }
    }
}
```

## 5. Working With `FlowResult` & Persisting Answers

`FlowResult` provides convenient typed accessors and conforms to `Codable`:

```swift
NotebookFlowView(fileName: "developer_survey_flow") { result in
    // Typed helpers:
    let platforms: [String] = result.choices("platforms")   // [] if unanswered
    let workflow: String? = result.choice("workflow")       // nil if unanswered
    let notes: String? = result.text("notes")               // nil if skipped

    // Encode directly to JSON Data for UserDefaults, disk, or REST APIs:
    if let jsonData = try? JSONEncoder().encode(result) {
        UserDefaults.standard.set(jsonData, forKey: "last_survey_result")
    }
}
```

## 6. Building a Custom UI with `FlowStateManager`

Need complete control over typography, animations, or custom screen chrome while reusing NotebookFlowKit's routing, validation, and back-stack engine? Drive `FlowStateManager` directly:

```swift
import SwiftUI
import NotebookFlowKit

struct CustomChromeFlowView: View {
    @StateObject private var manager: FlowStateManager

    init(flow: NotebookFlow) {
        _manager = StateObject(wrappedValue: FlowStateManager(flow: flow))
    }

    var body: some View {
        VStack(spacing: 24) {
            if let screen = manager.currentScreen {
                Text(screen.title)
                    .font(.title.bold())

                if screen.type == .choice {
                    ForEach(screen.options, id: \.self) { option in
                        Button(option) {
                            manager.selectChoice(option, for: screen.id)
                        }
                    }
                }

                HStack {
                    if manager.canGoBack {
                        Button("Back") { manager.goBack() }
                    }
                    Button(screen.type == .completion ? "Finish" : "Next") {
                        if case .completed(let result) = manager.advance() {
                            print("Finished:", result.answers)
                        }
                    }
                    .disabled(!manager.canAdvance)
                }
            }
        }
        .padding()
    }
}
```
