import SwiftUI
import NotebookFlowKit

struct ContentView: View {
    var body: some View {
        TabView {
            AgentPlaygroundTabView()
                .tabItem {
                    Label("Flow Agent", systemImage: "brain.head.profile")
                }

            FlowGalleryView()
                .tabItem {
                    Label("Gallery", systemImage: "rectangle.stack.fill")
                }

            LiveJSONPlaygroundView()
                .tabItem {
                    Label("JSON Lab", systemImage: "curlybraces")
                }

            AIFlowStudioView()
                .tabItem {
                    Label("Models & ML", systemImage: "sparkles")
                }
        }
    }
}

private struct AgentPlaygroundTabView: View {
    var body: some View {
        NavigationStack {
            NotebookFlowAgentView()
                .navigationTitle("Flow Agent")
                #if os(iOS)
                .navigationBarTitleDisplayMode(.inline)
                #endif
        }
    }
}

private struct FlowGalleryView: View {
    @State private var selectedPreset: DemoPresetFlow = .starter
    @State private var selectedTheme: DemoThemeOption = .basic
    @State private var showsProgress = true
    @State private var runID = UUID()
    @State private var latestResult: FlowResult?

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                controlsBar
                Divider()

                NotebookFlowView(
                    fileName: selectedPreset.rawValue,
                    theme: selectedTheme.theme,
                    showsProgress: showsProgress
                ) { result in
                    latestResult = result
                }
                .id("\(selectedPreset.rawValue)-\(runID.uuidString)")
            }
            .navigationTitle("NotebookFlowKit Gallery")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .automatic) {
                    Button {
                        latestResult = nil
                        runID = UUID()
                    } label: {
                        Label("Restart", systemImage: "arrow.counterclockwise")
                    }
                }
            }
            .sheet(item: Binding(
                get: { latestResult.map(IdentifiableResult.init(result:)) },
                set: { if $0 == nil { latestResult = nil } }
            )) { wrapper in
                ResultInspectorSheet(result: wrapper.result) {
                    latestResult = nil
                    runID = UUID()
                }
            }
        }
    }

    private var controlsBar: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                Picker("Flow", selection: $selectedPreset) {
                    ForEach(DemoPresetFlow.allCases) { preset in
                        Text(preset.title).tag(preset)
                    }
                }
                .pickerStyle(.menu)

                Picker("Theme", selection: $selectedTheme) {
                    ForEach(DemoThemeOption.allCases) { option in
                        Text(option.rawValue).tag(option)
                    }
                }
                .pickerStyle(.menu)

                Spacer()

                Toggle("Progress", isOn: $showsProgress)
                    .toggleStyle(.switch)
                    .labelsHidden()
                    .accessibilityLabel("Show progress bar")
            }

            Text(selectedPreset.summary)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
    }
}

private struct IdentifiableResult: Identifiable {
    let id = UUID()
    let result: FlowResult
}

struct ResultInspectorSheet: View {
    let result: FlowResult
    let onRestart: () -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section("Completed Flow") {
                    LabeledContent("Flow Name", value: result.flowName)
                    LabeledContent("Answers Collected", value: "\(result.answers.count)")
                }

                Section("Answers by Screen ID") {
                    if result.answers.isEmpty {
                        Text("No interactive answers were recorded in this flow.")
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(result.answers.keys.sorted(), id: \.self) { key in
                            if let answer = result.answers[key] {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(key)
                                        .font(.caption.monospaced())
                                        .foregroundStyle(.secondary)
                                    Text(answer.description)
                                        .font(.body.weight(.medium))
                                }
                                .padding(.vertical, 2)
                            }
                        }
                    }
                }

                if let encodedJSON = prettyPrintedJSON(for: result) {
                    Section("Codable FlowResult JSON") {
                        Text(encodedJSON)
                            .font(.caption.monospaced())
                            .textSelection(.enabled)
                    }
                }
            }
            .navigationTitle("Flow Result")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Run Again") {
                        dismiss()
                        onRestart()
                    }
                }
            }
        }
        #if os(macOS)
        .frame(minWidth: 460, minHeight: 420)
        #endif
    }

    private func prettyPrintedJSON(for result: FlowResult) -> String? {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        guard let data = try? encoder.encode(result) else { return nil }
        return String(data: data, encoding: .utf8)
    }
}

#Preview {
    ContentView()
}
