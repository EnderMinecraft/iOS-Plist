import Foundation
import SwiftUI
import UniformTypeIdentifiers

enum PlistFormatOption: String, CaseIterable, Identifiable {
    case xml = "XML"
    case binary = "Binary"

    var id: String { rawValue }

    var propertyListFormat: PropertyListSerialization.PropertyListFormat {
        switch self {
        case .xml: return .xml
        case .binary: return .binary
        }
    }

    init(from format: PropertyListSerialization.PropertyListFormat) {
        switch format {
        case .binary:
            self = .binary
        default:
            self = .xml
        }
    }
}

final class PlistDocumentStore: ObservableObject {
    @Published var rootNode: PlistNode
    @Published var format: PlistFormatOption
    @Published var fileName: String
    @Published var sourceURL: URL?
    @Published var hasUnsavedChanges: Bool = false

    init(
        rootNode: PlistNode = PlistNode(value: .dictionary([])),
        format: PlistFormatOption = .xml,
        fileName: String = "Untitled.plist",
        sourceURL: URL? = nil
    ) {
        self.rootNode = rootNode
        self.format = format
        self.fileName = fileName
        self.sourceURL = sourceURL
    }

    static func load(from url: URL) throws -> PlistDocumentStore {
        let didStartAccessing = url.startAccessingSecurityScopedResource()
        defer {
            if didStartAccessing {
                url.stopAccessingSecurityScopedResource()
            }
        }
        let data = try Data(contentsOf: url)
        let decoded = try PlistCodec.decode(data: data)
        return PlistDocumentStore(
            rootNode: decoded.root,
            format: PlistFormatOption(from: decoded.format),
            fileName: url.lastPathComponent,
            sourceURL: url
        )
    }

    func saveInPlace() throws {
        guard let url = sourceURL else {
            throw NSError(domain: "PlistEditor", code: 1, userInfo: [NSLocalizedDescriptionKey: "No file URL associated with this document."])
        }
        let data = try PlistCodec.encode(root: rootNode, format: format.propertyListFormat)
        let didStartAccessing = url.startAccessingSecurityScopedResource()
        defer {
            if didStartAccessing {
                url.stopAccessingSecurityScopedResource()
            }
        }
        try data.write(to: url, options: .atomic)
        hasUnsavedChanges = false
    }

    func exportData() throws -> Data {
        try PlistCodec.encode(root: rootNode, format: format.propertyListFormat)
    }

    func rawXMLString() throws -> String {
        let data = try PlistCodec.encode(root: rootNode, format: .xml)
        return String(data: data, encoding: .utf8) ?? ""
    }
}

struct ExportablePlistFile: FileDocument {
    static var readableContentTypes: [UTType] { [.propertyList, .xml] }
    static var writableContentTypes: [UTType] { [.propertyList] }

    var data: Data

    init(data: Data) {
        self.data = data
    }

    init(configuration: ReadConfiguration) throws {
        guard let fileData = configuration.file.regularFileContents else {
            throw CocoaError(.fileReadCorruptFile)
        }
        self.data = fileData
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: data)
    }
}
