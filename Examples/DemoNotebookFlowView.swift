import SwiftUI
import NotebookFlowKit

/// Drop-in SwiftUI example showing how to load a bundled flow JSON file
/// and inspect typed answers on completion.
struct DemoNotebookFlowView: View {
    @State private var completedResult: FlowResult?

    var body: some View {
        NotebookFlowView(fileName: "starter_flow", theme: .ocean) { result in
            completedResult = result
            print("Completed \(result.flowName):", result.answers)
        }
    }
}

#Preview("In-Memory Demo Flow") {
    NotebookFlowView(
        flow: NotebookFlow(
            name: "StarterFlow",
            screens: [
                FlowScreen(
                    id: "welcome",
                    type: .text,
                    title: "Welcome",
                    subtitle: "Let's personalize your app",
                    next: "goal"
                ),
                FlowScreen(
                    id: "goal",
                    type: .choice,
                    title: "What is your goal?",
                    options: ["Focus", "Fitness", "Learning"],
                    next: "done"
                ),
                FlowScreen(
                    id: "done",
                    type: .completion,
                    title: "You're ready",
                    subtitle: "Your setup is complete"
                ),
            ]
        ),
        theme: .ocean
    ) { result in
        print(result.answers)
    }
}
