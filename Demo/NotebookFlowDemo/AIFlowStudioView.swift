import SwiftUI
import NotebookFlowKit

struct AIFlowStudioView: View {
    @State private var selectedPreset: DemoPromptPreset = DemoPromptPreset.presets[0]
    @State private var generatedFlow: NotebookFlow?
    @State private var coreMLPrediction: CoreMLFlowPrediction?
    @State private var isGenerating = false
    @State private var errorMessage: String?
    @State private var showingSchemaPrompt = false
    @State private var latestResult: FlowResult?

    private let classifier = OnDeviceFlowDomainClassifier()

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                diagnosticsHeader
                Divider()

                if isGenerating {
                    ProgressView("Running Core ML & LLM pipeline…")
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if let errorMessage {
                    VStack(spacing: 12) {
                        Label("Generation failed", systemImage: "xmark.octagon.fill")
                            .font(.headline)
                        Text(errorMessage)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .padding(24)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if let generatedFlow {
                    NotebookFlowView(flow: generatedFlow, theme: .forest) { result in
                        latestResult = result
                    }
                } else {
                    VStack(spacing: 12) {
                        Image(systemName: "sparkles")
                            .font(.largeTitle)
                            .foregroundStyle(.secondary)
                        Text("Select a scenario above to inspect Core ML + Foundation Models pipeline.")
                            .font(.body)
                            .foregroundStyle(.secondary)
                    }
                    .padding(24)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
            .navigationTitle("Foundation Models & Core ML")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .automatic) {
                    Button {
                        showingSchemaPrompt = true
                    } label: {
                        Label("View Prompt", systemImage: "doc.text.magnifyingglass")
                    }
                }
            }
            .sheet(isPresented: $showingSchemaPrompt) {
                SchemaPromptSheet(userPrompt: selectedPreset.prompt)
            }
            .sheet(item: Binding(
                get: { latestResult.map(AIStudioResultItem.init(result:)) },
                set: { if $0 == nil { latestResult = nil } }
            )) { item in
                ResultInspectorSheet(result: item.result) {
                    latestResult = nil
                }
            }
            .task {
                if generatedFlow == nil {
                    await runGeneration(for: selectedPreset)
                }
            }
        }
    }

    private var diagnosticsHeader: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                Label(
                    NotebookFlowFoundationModel.currentAvailability.statusDescription,
                    systemImage: NotebookFlowFoundationModel.currentAvailability.isAvailable
                        ? "checkmark.seal.fill"
                        : "info.circle"
                )
                .font(.caption)
                .foregroundStyle(.secondary)

                Spacer()

                if let coreMLPrediction {
                    Text("Core ML: \(coreMLPrediction.label) (\(Int((coreMLPrediction.confidence * 100).rounded()))%)")
                        .font(.caption.monospaced().weight(.semibold))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color.accentColor.opacity(0.12))
                        .clipShape(Capsule())
                }
            }

            HStack(spacing: 12) {
                Picker("Scenario", selection: Binding(
                    get: { selectedPreset.id },
                    set: { id in
                        if let match = DemoPromptPreset.presets.first(where: { $0.id == id }) {
                            selectedPreset = match
                        }
                    }
                )) {
                    ForEach(DemoPromptPreset.presets) { preset in
                        Text(preset.title).tag(preset.id)
                    }
                }
                .pickerStyle(.menu)

                Spacer()

                Button {
                    Task {
                        await runGeneration(for: selectedPreset)
                    }
                } label: {
                    Label("Run Pipeline", systemImage: "wand.and.stars")
                }
                .buttonStyle(.borderedProminent)
                .disabled(isGenerating)
            }

            Text("Prompt: \"\(selectedPreset.prompt)\"")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
    }

    @MainActor
    private func runGeneration(for preset: DemoPromptPreset) async {
        isGenerating = true
        errorMessage = nil

        coreMLPrediction = try? await classifier.predict(text: preset.prompt)

        let fallback = DemoMockLLMProvider(response: preset.mockResponse)
        let generator = NotebookFlowAIGenerator.adaptive(fallback: fallback)

        do {
            generatedFlow = try await generator.generateFlow(from: preset.prompt)
        } catch {
            errorMessage = error.localizedDescription
        }

        isGenerating = false
    }
}

private struct SchemaPromptSheet: View {
    let userPrompt: String
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                Text(NotebookFlowPromptBuilder().buildPrompt(from: userPrompt))
                    .font(.caption.monospaced())
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(16)
            }
            .navigationTitle("NotebookFlowPromptBuilder Output")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        #if os(macOS)
        .frame(minWidth: 520, minHeight: 460)
        #endif
    }
}

private struct AIStudioResultItem: Identifiable {
    let id = UUID()
    let result: FlowResult
}
