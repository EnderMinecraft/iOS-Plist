import SwiftUI
import UIKit

struct PlistEditorView: View {
    let title: String
    @Binding var nodeValue: PlistValue
    let onMutate: () -> Void

    @State private var searchText: String = ""
    @State private var showingAddSheet: Bool = false
    @State private var editingTarget: EditTarget?

    struct EditTarget: Identifiable {
        let id = UUID()
        let index: Int
        let key: String?
        let value: PlistValue
    }

    var body: some View {
        List {
            Section(header: searchHeader) {
                contentRows
            }

        }
        .listStyle(InsetGroupedListStyle())
        .navigationBarTitle(title, displayMode: .inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button(action: { showingAddSheet = true }) {
                    Image(systemName: "plus")
                }
            }
        }
        .sheet(isPresented: $showingAddSheet, onDismiss: {
            showingAddSheet = false
        }) {
            AddItemSheet(
                requiresKey: isDictionary,
                existingKeys: existingDictionaryKeys,
                onAdd: { key, newValue in
                    addEntry(key: key, value: newValue)
                }
            )
        }
        .sheet(item: $editingTarget, onDismiss: {
            editingTarget = nil
        }) { target in
            NodeDetailEditorView(
                initialKey: target.key,
                initialValue: target.value,
                existingKeys: existingDictionaryKeys,
                onSave: { updatedKey, updatedValue in
                    updateEntry(at: target.index, key: updatedKey, value: updatedValue)
                }
            )
            .id(target.id)
            .onDisappear {
                if editingTarget?.id == target.id {
                    editingTarget = nil
                }
            }
        }
    }

    private var isDictionary: Bool {
        if case .dictionary = nodeValue { return true }
        return false
    }

    private var existingDictionaryKeys: Set<String> {
        if case .dictionary(let entries) = nodeValue {
            return Set(entries.map { $0.key })
        }
        return []
    }

    @ViewBuilder
    private var searchHeader: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .foregroundColor(.secondary)
            TextField("Filter keys or values", text: $searchText)
                .textFieldStyle(PlainTextFieldStyle())
                .autocapitalization(.none)
                .disableAutocorrection(true)
            if !searchText.isEmpty {
                Button(action: { searchText = "" }) {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundColor(.secondary)
                }
            }
        }
        .padding(8)
        .background(Color(.secondarySystemGroupedBackground))
        .cornerRadius(10)
        .textCase(nil)
        .padding(.bottom, 6)
    }

    @ViewBuilder
    private var contentRows: some View {
        switch nodeValue {
        case .dictionary(let entries):
            let filteredIndices = entries.indices.filter { idx in
                if searchText.isEmpty { return true }
                let entry = entries[idx]
                return entry.key.localizedCaseInsensitiveContains(searchText)
                    || entry.value.summary.localizedCaseInsensitiveContains(searchText)
            }
            if filteredIndices.isEmpty {
                emptyRow
            } else {
                ForEach(filteredIndices, id: \.self) { idx in
                    dictionaryRow(at: idx, entry: entries[idx])
                }
                .onDelete { offsets in
                    deleteDictionaryEntries(filteredIndices: filteredIndices, offsets: offsets)
                }
            }

        case .array(let items):
            let filteredIndices = items.indices.filter { idx in
                if searchText.isEmpty { return true }
                return items[idx].value.summary.localizedCaseInsensitiveContains(searchText)
                    || "Item \(idx)".localizedCaseInsensitiveContains(searchText)
            }
            if filteredIndices.isEmpty {
                emptyRow
            } else {
                ForEach(filteredIndices, id: \.self) { idx in
                    arrayRow(at: idx, node: items[idx])
                }
                .onDelete { offsets in
                    deleteArrayItems(filteredIndices: filteredIndices, offsets: offsets)
                }
            }

        default:
            Text("Unsupported container")
                .foregroundColor(.secondary)
        }
    }

    private var emptyRow: some View {
        HStack {
            Spacer()
            VStack(spacing: 6) {
                Image(systemName: "tray")
                    .font(.title2)
                    .foregroundColor(.secondary)
                Text(searchText.isEmpty ? "No entries yet" : "No matching entries")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
            .padding(.vertical, 20)
            Spacer()
        }
    }

    @ViewBuilder
    private func dictionaryRow(at index: Int, entry: PlistEntry) -> some View {
        if case .dictionary = entry.value {
            NavigationLink(
                destination: PlistEditorView(
                    title: entry.key,
                    nodeValue: dictionaryEntryBinding(at: index),
                    onMutate: onMutate
                )
            ) {
                PlistRowView(title: entry.key, value: entry.value, showEditChevron: false)
            }
            .contextMenu {
                dictionaryContextMenu(at: index, entry: entry)
            }
        } else if case .array = entry.value {
            NavigationLink(
                destination: PlistEditorView(
                    title: entry.key,
                    nodeValue: dictionaryEntryBinding(at: index),
                    onMutate: onMutate
                )
            ) {
                PlistRowView(title: entry.key, value: entry.value, showEditChevron: false)
            }
            .contextMenu {
                dictionaryContextMenu(at: index, entry: entry)
            }
        } else {
            Button(action: {
                editingTarget = EditTarget(index: index, key: entry.key, value: entry.value)
            }) {
                PlistRowView(title: entry.key, value: entry.value, showEditChevron: true)
            }
            .buttonStyle(PlainButtonStyle())
            .contextMenu {
                dictionaryContextMenu(at: index, entry: entry)
            }
        }
    }

    @ViewBuilder
    private func arrayRow(at index: Int, node: PlistNode) -> some View {
        let label = "Item \(index)"
        if case .dictionary = node.value {
            NavigationLink(
                destination: PlistEditorView(
                    title: label,
                    nodeValue: arrayItemBinding(at: index),
                    onMutate: onMutate
                )
            ) {
                PlistRowView(title: label, value: node.value, showEditChevron: false)
            }
            .contextMenu {
                arrayContextMenu(at: index, node: node)
            }
        } else if case .array = node.value {
            NavigationLink(
                destination: PlistEditorView(
                    title: label,
                    nodeValue: arrayItemBinding(at: index),
                    onMutate: onMutate
                )
            ) {
                PlistRowView(title: label, value: node.value, showEditChevron: false)
            }
            .contextMenu {
                arrayContextMenu(at: index, node: node)
            }
        } else {
            Button(action: {
                editingTarget = EditTarget(index: index, key: nil, value: node.value)
            }) {
                PlistRowView(title: label, value: node.value, showEditChevron: true)
            }
            .buttonStyle(PlainButtonStyle())
            .contextMenu {
                arrayContextMenu(at: index, node: node)
            }
        }
    }

    @ViewBuilder
    private func dictionaryContextMenu(at index: Int, entry: PlistEntry) -> some View {
        Button(action: {
            editingTarget = EditTarget(index: index, key: entry.key, value: entry.value)
        }) {
            Label("Edit Key & Value", systemImage: "pencil")
        }

        Button(action: {
            UIPasteboard.general.string = entry.key
            triggerHaptic(.light)
        }) {
            Label("Copy Key", systemImage: "key")
        }

        Button(action: {
            UIPasteboard.general.string = entry.value.summary
            triggerHaptic(.light)
        }) {
            Label("Copy Value", systemImage: "doc.on.doc")
        }

        Button(action: {
            duplicateDictionaryEntry(at: index)
        }) {
            Label("Duplicate", systemImage: "plus.square.on.square")
        }

        Button(action: {
            deleteSingleDictionaryEntry(at: index)
        }) {
            Label("Delete", systemImage: "trash")
        }
    }

    @ViewBuilder
    private func arrayContextMenu(at index: Int, node: PlistNode) -> some View {
        Button(action: {
            editingTarget = EditTarget(index: index, key: nil, value: node.value)
        }) {
            Label("Edit Value", systemImage: "pencil")
        }

        Button(action: {
            UIPasteboard.general.string = node.value.summary
            triggerHaptic(.light)
        }) {
            Label("Copy Value", systemImage: "doc.on.doc")
        }

        Button(action: {
            duplicateArrayItem(at: index)
        }) {
            Label("Duplicate", systemImage: "plus.square.on.square")
        }

        Button(action: {
            deleteSingleArrayItem(at: index)
        }) {
            Label("Delete", systemImage: "trash")
        }
    }

    private func triggerHaptic(_ style: UIImpactFeedbackGenerator.FeedbackStyle) {
        let generator = UIImpactFeedbackGenerator(style: style)
        generator.impactOccurred()
    }

    private func duplicateDictionaryEntry(at index: Int) {
        guard case .dictionary(var entries) = nodeValue, entries.indices.contains(index) else { return }
        let source = entries[index]
        var copyKey = "\(source.key) Copy"
        var counter = 2
        let existing = Set(entries.map { $0.key })
        while existing.contains(copyKey) {
            copyKey = "\(source.key) Copy \(counter)"
            counter += 1
        }
        entries.append(PlistEntry(key: copyKey, value: source.value))
        entries.sort { $0.key.localizedCaseInsensitiveCompare($1.key) == .orderedAscending }
        nodeValue = .dictionary(entries)
        triggerHaptic(.medium)
        onMutate()
    }

    private func duplicateArrayItem(at index: Int) {
        guard case .array(var items) = nodeValue, items.indices.contains(index) else { return }
        items.insert(PlistNode(value: items[index].value), at: index + 1)
        nodeValue = .array(items)
        triggerHaptic(.medium)
        onMutate()
    }

    private func deleteSingleDictionaryEntry(at index: Int) {
        guard case .dictionary(var entries) = nodeValue, entries.indices.contains(index) else { return }
        entries.remove(at: index)
        nodeValue = .dictionary(entries)
        triggerHaptic(.medium)
        onMutate()
    }

    private func deleteSingleArrayItem(at index: Int) {
        guard case .array(var items) = nodeValue, items.indices.contains(index) else { return }
        items.remove(at: index)
        nodeValue = .array(items)
        triggerHaptic(.medium)
        onMutate()
    }

    private func dictionaryEntryBinding(at index: Int) -> Binding<PlistValue> {
        Binding(
            get: {
                if case .dictionary(let entries) = nodeValue, entries.indices.contains(index) {
                    return entries[index].value
                }
                return .dictionary([])
            },
            set: { newValue in
                if case .dictionary(var entries) = nodeValue, entries.indices.contains(index) {
                    entries[index].value = newValue
                    nodeValue = .dictionary(entries)
                    onMutate()
                }
            }
        )
    }

    private func arrayItemBinding(at index: Int) -> Binding<PlistValue> {
        Binding(
            get: {
                if case .array(let items) = nodeValue, items.indices.contains(index) {
                    return items[index].value
                }
                return .array([])
            },
            set: { newValue in
                if case .array(var items) = nodeValue, items.indices.contains(index) {
                    items[index].value = newValue
                    nodeValue = .array(items)
                    onMutate()
                }
            }
        )
    }

    private func addEntry(key: String?, value: PlistValue) {
        switch nodeValue {
        case .dictionary(var entries):
            guard let key = key else { return }
            entries.append(PlistEntry(key: key, value: value))
            entries.sort { $0.key.localizedCaseInsensitiveCompare($1.key) == .orderedAscending }
            nodeValue = .dictionary(entries)
            onMutate()
        case .array(var items):
            items.append(PlistNode(value: value))
            nodeValue = .array(items)
            onMutate()
        default:
            break
        }
    }

    private func updateEntry(at index: Int, key: String?, value: PlistValue) {
        switch nodeValue {
        case .dictionary(var entries):
            guard entries.indices.contains(index), let key = key else { return }
            entries[index].key = key
            entries[index].value = value
            entries.sort { $0.key.localizedCaseInsensitiveCompare($1.key) == .orderedAscending }
            nodeValue = .dictionary(entries)
            onMutate()
        case .array(var items):
            guard items.indices.contains(index) else { return }
            items[index].value = value
            nodeValue = .array(items)
            onMutate()
        default:
            break
        }
    }

    private func deleteDictionaryEntries(filteredIndices: [Int], offsets: IndexSet) {
        guard case .dictionary(var entries) = nodeValue else { return }
        let indicesToRemove = offsets.map { filteredIndices[$0] }.sorted(by: >)
        for idx in indicesToRemove {
            entries.remove(at: idx)
        }
        nodeValue = .dictionary(entries)
        onMutate()
    }

    private func deleteArrayItems(filteredIndices: [Int], offsets: IndexSet) {
        guard case .array(var items) = nodeValue else { return }
        let indicesToRemove = offsets.map { filteredIndices[$0] }.sorted(by: >)
        for idx in indicesToRemove {
            items.remove(at: idx)
        }
        nodeValue = .array(items)
        onMutate()
    }
}
