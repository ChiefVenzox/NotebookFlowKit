import Foundation
import NotebookFlowKit

enum DemoPresetFlow: String, CaseIterable, Identifiable, Sendable {
    case starter = "starter_flow"
    case conditional = "conditional_flow"
    case survey = "developer_survey_flow"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .starter:
            "Starter Onboarding"
        case .conditional:
            "Conditional Branching"
        case .survey:
            "Multi-Choice Survey"
        }
    }

    var summary: String {
        switch self {
        case .starter:
            "Linear 4-step onboarding with text, single choice, text input, and completion."
        case .conditional:
            "Routes users to Focus, Fitness, or Learning screens based on their selected goal."
        case .survey:
            "Combines multi-choice checklists, optional input, and conditional follow-ups."
        }
    }
}

enum DemoThemeOption: String, CaseIterable, Identifiable, Sendable {
    case basic = "Basic"
    case ocean = "Ocean"
    case forest = "Forest"
    case warm = "Warm"

    var id: String { rawValue }

    var theme: NotebookFlowTheme {
        switch self {
        case .basic:
            .basic
        case .ocean:
            .ocean
        case .forest:
            .forest
        case .warm:
            .warm
        }
    }
}

struct DemoPromptPreset: Identifiable, Sendable {
    let id: String
    let title: String
    let prompt: String
    let mockResponse: String

    static let presets: [DemoPromptPreset] = [
        DemoPromptPreset(
            id: "meditation",
            title: "Meditation Onboarding",
            prompt: "Create a calm 4-step onboarding flow for a daily mindfulness and breathing app.",
            mockResponse: """
            ```json
            {
              "name": "MindfulnessOnboarding",
              "screens": [
                {
                  "id": "welcome",
                  "type": "text",
                  "title": "Take a deep breath",
                  "subtitle": "Let's build a calm daily mindfulness ritual in under a minute.",
                  "next": "experience"
                },
                {
                  "id": "experience",
                  "type": "choice",
                  "title": "Have you practiced meditation before?",
                  "options": ["Brand new", "Occasionally", "Daily practitioner"],
                  "next": {
                    "Brand new": "guided_intro",
                    "default": "session_length"
                  }
                },
                {
                  "id": "guided_intro",
                  "type": "text",
                  "title": "Guided step-by-step",
                  "subtitle": "We'll start with gentle 3-minute voice-guided breathing sessions.",
                  "next": "session_length"
                },
                {
                  "id": "session_length",
                  "type": "choice",
                  "title": "Preferred session length",
                  "options": ["3 minutes", "10 minutes", "20 minutes"],
                  "next": "done"
                },
                {
                  "id": "done",
                  "type": "completion",
                  "title": "Your sanctuary is ready",
                  "subtitle": "Enjoy your first session whenever you're ready."
                }
              ]
            }
            ```
            """
        ),
        DemoPromptPreset(
            id: "swift_quiz",
            title: "SwiftUI Mini Quiz",
            prompt: "Create a quick interactive quiz checking SwiftUI state management topics.",
            mockResponse: """
            {
              "name": "SwiftUIQuiz",
              "screens": [
                {
                  "id": "intro",
                  "type": "text",
                  "title": "SwiftUI Knowledge Check",
                  "subtitle": "Two quick questions to tailor your study plan.",
                  "next": "wrapper_question"
                },
                {
                  "id": "wrapper_question",
                  "type": "choice",
                  "title": "Which wrapper owns a reference-type ObservableObject lifecycle?",
                  "options": ["@StateObject", "@Binding", "@Environment"],
                  "next": "topics"
                },
                {
                  "id": "topics",
                  "type": "multiChoice",
                  "title": "Which topics do you want to practice next?",
                  "options": ["Animations", "Concurrency", "NavigationStack", "Custom Layouts"],
                  "next": "done"
                },
                {
                  "id": "done",
                  "type": "completion",
                  "title": "Study plan generated",
                  "subtitle": "Your answers were captured cleanly in FlowResult."
                }
              ]
            }
            """
        ),
        DemoPromptPreset(
            id: "workspace_setup",
            title: "Team Workspace Wizard",
            prompt: "Create a setup wizard for a developer productivity app.",
            mockResponse: """
            {
              "name": "WorkspaceWizard",
              "screens": [
                {
                  "id": "workspace_name",
                  "type": "input",
                  "title": "Name your workspace",
                  "subtitle": "You can change this anytime in Settings.",
                  "placeholder": "Acme Engineering",
                  "next": "integrations"
                },
                {
                  "id": "integrations",
                  "type": "multiChoice",
                  "title": "Enable starter integrations",
                  "options": ["GitHub", "Jupyter Notebooks", "CI Alerts", "Linear"],
                  "required": false,
                  "next": "done"
                },
                {
                  "id": "done",
                  "type": "completion",
                  "title": "Workspace created",
                  "subtitle": "You're ready to collaborate."
                }
              ]
            }
            """
        ),
    ]
}

struct DemoMockLLMProvider: NotebookFlowLLMProvider {
    let response: String

    func generate(prompt: String) async throws -> String {
        try await Task.sleep(nanoseconds: 250_000_000)
        return response
    }
}
