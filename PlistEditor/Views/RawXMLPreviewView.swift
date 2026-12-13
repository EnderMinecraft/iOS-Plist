import SwiftUI

struct RawXMLPreviewView: View {
    @Environment(\.presentationMode) private var presentationMode
    let xmlText: String
    let formatLabel: String

    @State private var copied: Bool = false

    var body: some View {
        NavigationView {
            ScrollView {
                Text(xmlText)
                    .font(.system(.footnote, design: .monospaced))
                    .foregroundColor(.primary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding()
            }
            .background(Color(.systemGroupedBackground))
            .navigationBarTitle("XML Source (\(formatLabel))", displayMode: .inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") {
                        presentationMode.wrappedValue.dismiss()
                    }
                }
                ToolbarItem(placement: .primaryAction) {
                    Button(action: {
                        UIPasteboard.general.string = xmlText
                        copied = true
                    }) {
                        Image(systemName: copied ? "checkmark" : "doc.on.doc")
                    }
                }
            }
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }
}
