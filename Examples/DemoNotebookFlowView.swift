import SwiftUI
import NotebookFlowKit

struct DemoNotebookFlowView: View {
    @State private var completedAnswers: [String: FlowAnswer] = [:]

    var body: some View {
        NotebookFlowView(fileName: "starter_flow") { result in
            completedAnswers = result.answers
            print(result.answers)
        }
    }
}

struct DemoNotebookFlowView_Previews: PreviewProvider {
    static var previews: some View {
        DemoNotebookFlowView()
    }
}
