import SwiftUI
import NotebookFlowKit

struct LiveJSONPlaygroundView: View {
    @State private var jsonText: String = Self.defaultJSON
    @State private var latestResult: FlowResult?

    private var decodedResult: Result<NotebookFlow, Error> {
        let normalized = Self.normalizeSmartQuotes(in: jsonText)
        return Result {
            try NotebookFlowLoader().decode(jsonString: normalized)
        }
    }

    var body: some View {
        NavigationStack {
            GeometryReader { proxy in
                if proxy.size.width >= 760 {
                    HStack(spacing: 0) {
                        editorPane
                            .frame(width: proxy.size.width * 0.48)
                        Divider()
                        previewPane
                    }
                } else {
                    VStack(spacing: 0) {
                        editorPane
                            .frame(height: proxy.size.height * 0.42)
                        Divider()
                        previewPane
                    }
                }
            }
            .navigationTitle("Live JSON Lab")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .automatic) {
                    Button("Reset Sample") {
                        jsonText = Self.defaultJSON
                    }
                }
            }
            .sheet(item: Binding(
                get: { latestResult.map(PlaygroundResultItem.init(result:)) },
                set: { if $0 == nil { latestResult = nil } }
            )) { item in
                ResultInspectorSheet(result: item.result) {
                    latestResult = nil
                }
            }
        }
    }

    private var editorPane: some View {
        VStack(alignment: .leading, spacing: 8) {
            validationBanner

            TextEditor(text: $jsonText)
                .font(.system(.footnote, design: .monospaced))
                .autocorrectionDisabled()
                #if os(iOS)
                .textInputAutocapitalization(.never)
                #endif
                .padding(8)
        }
        .padding(12)
    }

    @ViewBuilder
    private var validationBanner: some View {
        switch decodedResult {
        case .success(let flow):
            Label(
                "Valid flow: \(flow.name) (\(flow.screens.count) screens)",
                systemImage: "checkmark.seal.fill"
            )
            .font(.caption.weight(.medium))
            .foregroundStyle(.green)
        case .failure(let error):
            Label(error.localizedDescription, systemImage: "exclamationmark.triangle.fill")
                .font(.caption.weight(.medium))
                .foregroundStyle(.red)
                .lineLimit(2)
        }
    }

    @ViewBuilder
    private var previewPane: some View {
        switch decodedResult {
        case .success(let flow):
            NotebookFlowView(flow: flow, theme: .ocean) { result in
                latestResult = result
            }
        case .failure(let error):
            VStack(alignment: .leading, spacing: 10) {
                Label("Fix JSON to preview flow", systemImage: "wrench.and.screwdriver")
                    .font(.headline)
                Text(error.localizedDescription)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .padding(24)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private static func normalizeSmartQuotes(in input: String) -> String {
        input
            .replacingOccurrences(of: "\u{201C}", with: "\"")
            .replacingOccurrences(of: "\u{201D}", with: "\"")
            .replacingOccurrences(of: "\u{2018}", with: "'")
            .replacingOccurrences(of: "\u{2019}", with: "'")
    }

    private static let defaultJSON = """
    {
      "name": "LivePlaygroundFlow",
      "screens": [
        {
          "id": "welcome",
          "type": "text",
          "title": "Edit this JSON live",
          "subtitle": "Change titles, add options, or test conditional routes.",
          "next": "role"
        },
        {
          "id": "role",
          "type": "choice",
          "title": "How will you author flows?",
          "options": ["Jupyter Notebook", "Plain JSON", "AI Prompt"],
          "next": "done"
        },
        {
          "id": "done",
          "type": "completion",
          "title": "Live validation passed!",
          "subtitle": "Tap Done to inspect the FlowResult payload."
        }
      ]
    }
    """
}

private struct PlaygroundResultItem: Identifiable {
    let id = UUID()
    let result: FlowResult
}
