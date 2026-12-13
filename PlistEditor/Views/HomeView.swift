import SwiftUI
import UniformTypeIdentifiers

struct XMLPreviewItem: Identifiable {
    let id = UUID()
    let xmlText: String
    let formatLabel: String
}

struct HomeView: View {
    @StateObject private var document = PlistDocumentStore()

    @State private var showingImporter: Bool = false
    @State private var showingExporter: Bool = false
    @State private var exportFile: ExportablePlistFile?
    @State private var xmlPreviewItem: XMLPreviewItem?
    @State private var showingNewRootSheet: Bool = false
    @State private var alertMessage: String?

    var body: some View {
        NavigationView {
            ZStack(alignment: .bottom) {
                VStack(spacing: 0) {
                    statusBanner

                    PlistEditorView(
                        title: document.fileName,
                        nodeValue: $document.rootNode.value,
                        onMutate: {
                            document.hasUnsavedChanges = true
                        }
                    )
                }

                floatingLiquidGlassBar
                    .padding(.horizontal, 16)
                    .padding(.bottom, 10)
            }
            .navigationBarTitle(document.fileName, displayMode: .inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Menu {
                        Button(action: { showingImporter = true }) {
                            Label("Open .plist File", systemImage: "folder")
                        }
                        Button(action: { showingNewRootSheet = true }) {
                            Label("New Property List", systemImage: "doc.badge.plus")
                        }
                        Divider()
                        Button(action: { previewXML() }) {
                            Label("Preview XML Source", systemImage: "chevron.left.slash.chevron.right")
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                    }
                }

                ToolbarItemGroup(placement: .navigationBarTrailing) {
                    Menu {
                        if document.sourceURL != nil {
                            Button(action: { saveInPlace() }) {
                                Label("Save Changes", systemImage: "square.and.arrow.down")
                            }
                        }
                        Button(action: { prepareExport(format: .xml) }) {
                            Label("Export as XML Plist", systemImage: "doc.plaintext")
                        }
                        Button(action: { prepareExport(format: .binary) }) {
                            Label("Export as Binary Plist", systemImage: "cpu")
                        }
                    } label: {
                        Image(systemName: "square.and.arrow.up")
                    }
                }
            }
        }
        .navigationViewStyle(StackNavigationViewStyle())
        // Separate presentation anchors so SwiftUI never drops .sheet / .fileImporter / .fileExporter
        .background(
            Color.clear.fileImporter(
                isPresented: $showingImporter,
                allowedContentTypes: [.propertyList, .xml, .data],
                allowsMultipleSelection: false
            ) { result in
                handleImport(result)
            }
        )
        .background(
            Color.clear.fileExporter(
                isPresented: $showingExporter,
                document: exportFile,
                contentType: .propertyList,
                defaultFilename: document.fileName
            ) { result in
                if case .failure(let error) = result {
                    alertMessage = error.localizedDescription
                } else {
                    document.hasUnsavedChanges = false
                }
            }
        )
        .background(
            Color.clear.sheet(item: $xmlPreviewItem) { item in
                RawXMLPreviewView(xmlText: item.xmlText, formatLabel: item.formatLabel)
            }
        )
        .background(
            Color.clear.actionSheet(isPresented: $showingNewRootSheet) {
                ActionSheet(
                    title: Text("New Property List"),
                    message: Text("Choose the root container type."),
                    buttons: [
                        .default(Text("Dictionary Root")) {
                            resetDocument(root: .dictionary([]))
                        },
                        .default(Text("Array Root")) {
                            resetDocument(root: .array([]))
                        },
                        .cancel()
                    ]
                )
            }
        )
        .alert(isPresented: Binding(
            get: { alertMessage != nil },
            set: { if !$0 { alertMessage = nil } }
        )) {
            Alert(
                title: Text("PlistEditor"),
                message: Text(alertMessage ?? ""),
                dismissButton: .default(Text("OK"))
            )
        }
        .onOpenURL { url in
            loadFromURL(url)
        }
    }

    private var floatingLiquidGlassBar: some View {
        AdaptiveGlassBar {
            HStack(spacing: 10) {
                Button(action: { showingImporter = true }) {
                    Label("Open", systemImage: "folder")
                        .font(.system(size: 14, weight: .semibold))
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                }
                .foregroundColor(.primary)
                .adaptiveGlassCapsule(interactive: true)

                Button(action: { previewXML() }) {
                    Label("XML", systemImage: "chevron.left.slash.chevron.right")
                        .font(.system(size: 14, weight: .semibold))
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                }
                .foregroundColor(.primary)
                .adaptiveGlassCapsule(interactive: true)

                Button(action: { prepareExport(format: document.format) }) {
                    Label("Export", systemImage: "square.and.arrow.up")
                        .font(.system(size: 14, weight: .semibold))
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                }
                .foregroundColor(.accentColor)
                .adaptiveGlassCapsule(interactive: true)
            }
        }
    }

    private var statusBanner: some View {
        HStack(spacing: 10) {
            Picker("Format", selection: $document.format) {
                ForEach(PlistFormatOption.allCases) { fmt in
                    Text(fmt.rawValue).tag(fmt)
                }
            }
            .pickerStyle(SegmentedPickerStyle())
            .frame(maxWidth: 160)
            .onChange(of: document.format) { _ in
                document.hasUnsavedChanges = true
            }

            Spacer()

            if document.hasUnsavedChanges {
                Text("Edited")
                    .font(.caption)
                    .fontWeight(.semibold)
                    .foregroundColor(.orange)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.orange.opacity(0.15))
                    .cornerRadius(6)
            } else {
                Text(document.rootNode.value.valueType.shortLabel)
                    .font(.caption)
                    .fontWeight(.semibold)
                    .foregroundColor(.secondary)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .background(Color(.secondarySystemBackground))
    }

    private func handleImport(_ result: Result<[URL], Error>) {
        switch result {
        case .success(let urls):
            guard let url = urls.first else { return }
            loadFromURL(url)
        case .failure(let error):
            alertMessage = error.localizedDescription
        }
    }

    private func loadFromURL(_ url: URL) {
        do {
            let loaded = try PlistDocumentStore.load(from: url)
            document.rootNode = loaded.rootNode
            document.format = loaded.format
            document.fileName = loaded.fileName
            document.sourceURL = loaded.sourceURL
            document.hasUnsavedChanges = false
        } catch {
            alertMessage = "Failed to open property list: \(error.localizedDescription)"
        }
    }

    private func resetDocument(root: PlistValue) {
        document.rootNode = PlistNode(value: root)
        document.fileName = "Untitled.plist"
        document.sourceURL = nil
        document.format = .xml
        document.hasUnsavedChanges = false
    }

    private func saveInPlace() {
        do {
            try document.saveInPlace()
        } catch {
            alertMessage = "Could not save in place: \(error.localizedDescription)"
        }
    }

    private func prepareExport(format: PlistFormatOption) {
        document.format = format
        do {
            let data = try document.exportData()
            exportFile = ExportablePlistFile(data: data)
            showingExporter = true
        } catch {
            alertMessage = "Export failed: \(error.localizedDescription)"
        }
    }

    private func previewXML() {
        do {
            let xml = try document.rawXMLString()
            xmlPreviewItem = XMLPreviewItem(xmlText: xml, formatLabel: document.format.rawValue)
        } catch {
            alertMessage = "Unable to render XML preview: \(error.localizedDescription)"
        }
    }
}
