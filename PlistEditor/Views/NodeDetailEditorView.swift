import SwiftUI

struct NodeDetailEditorView: View {
    @Environment(\.presentationMode) private var presentationMode

    let initialKey: String?
    let initialValue: PlistValue
    let existingKeys: Set<String>
    let onSave: (String?, PlistValue) -> Void

    @State private var keyName: String
    @State private var selectedType: PlistValueType
    @State private var stringValue: String
    @State private var intValueText: String
    @State private var realValueText: String
    @State private var boolValue: Bool
    @State private var dateValue: Date
    @State private var base64Text: String

    init(
        initialKey: String?,
        initialValue: PlistValue,
        existingKeys: Set<String>,
        onSave: @escaping (String?, PlistValue) -> Void
    ) {
        self.initialKey = initialKey
        self.initialValue = initialValue
        self.existingKeys = existingKeys
        self.onSave = onSave

        _keyName = State(initialValue: initialKey ?? "")
        _selectedType = State(initialValue: initialValue.valueType)

        switch initialValue {
        case .string(let s):
            _stringValue = State(initialValue: s)
            _intValueText = State(initialValue: "0")
            _realValueText = State(initialValue: "0.0")
            _boolValue = State(initialValue: false)
            _dateValue = State(initialValue: Date())
            _base64Text = State(initialValue: "")
        case .integer(let i):
            _stringValue = State(initialValue: String(i))
            _intValueText = State(initialValue: String(i))
            _realValueText = State(initialValue: String(Double(i)))
            _boolValue = State(initialValue: i != 0)
            _dateValue = State(initialValue: Date())
            _base64Text = State(initialValue: "")
        case .real(let d):
            _stringValue = State(initialValue: String(d))
            _intValueText = State(initialValue: String(Int64(d)))
            _realValueText = State(initialValue: String(d))
            _boolValue = State(initialValue: d != 0)
            _dateValue = State(initialValue: Date())
            _base64Text = State(initialValue: "")
        case .boolean(let b):
            _stringValue = State(initialValue: b ? "YES" : "NO")
            _intValueText = State(initialValue: b ? "1" : "0")
            _realValueText = State(initialValue: b ? "1.0" : "0.0")
            _boolValue = State(initialValue: b)
            _dateValue = State(initialValue: Date())
            _base64Text = State(initialValue: "")
        case .date(let date):
            _stringValue = State(initialValue: ISO8601DateFormatter().string(from: date))
            _intValueText = State(initialValue: "0")
            _realValueText = State(initialValue: "0.0")
            _boolValue = State(initialValue: false)
            _dateValue = State(initialValue: date)
            _base64Text = State(initialValue: "")
        case .data(let data):
            _stringValue = State(initialValue: String(data: data, encoding: .utf8) ?? "")
            _intValueText = State(initialValue: "0")
            _realValueText = State(initialValue: "0.0")
            _boolValue = State(initialValue: false)
            _dateValue = State(initialValue: Date())
            _base64Text = State(initialValue: data.base64EncodedString())
        case .dictionary, .array:
            _stringValue = State(initialValue: "")
            _intValueText = State(initialValue: "0")
            _realValueText = State(initialValue: "0.0")
            _boolValue = State(initialValue: false)
            _dateValue = State(initialValue: Date())
            _base64Text = State(initialValue: "")
        }
    }

    private var duplicateKeyError: Bool {
        guard let initialKey = initialKey else { return false }
        let trimmed = keyName.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed != initialKey && existingKeys.contains(trimmed)
    }

    private var isValid: Bool {
        if initialKey != nil {
            let trimmed = keyName.trimmingCharacters(in: .whitespacesAndNewlines)
            if trimmed.isEmpty || duplicateKeyError {
                return false
            }
        }
        switch selectedType {
        case .integer:
            return Int64(intValueText.trimmingCharacters(in: .whitespaces)) != nil
        case .real:
            return Double(realValueText.trimmingCharacters(in: .whitespaces)) != nil
        case .data:
            let trimmed = base64Text.trimmingCharacters(in: .whitespacesAndNewlines)
            return trimmed.isEmpty || Data(base64Encoded: trimmed) != nil
        default:
            return true
        }
    }

    var body: some View {
        NavigationView {
            Form {
                if initialKey != nil {
                    Section(header: Text("Key")) {
                        TextField("Key name", text: $keyName)
                            .autocapitalization(.none)
                            .disableAutocorrection(true)

                        if duplicateKeyError {
                            Text("Another entry already uses this key.")
                                .font(.caption)
                                .foregroundColor(.red)
                        }
                    }
                }

                Section(header: Text("Value Type")) {
                    Picker("Type", selection: $selectedType) {
                        ForEach(PlistValueType.allCases) { type in
                            Text(type.rawValue).tag(type)
                        }
                    }
                }

                Section(header: Text("Value")) {
                    switch selectedType {
                    case .string:
                        TextEditor(text: $stringValue)
                            .frame(minHeight: 110)
                            .font(.system(.body, design: .monospaced))
                    case .integer:
                        TextField("Integer", text: $intValueText)
                            .keyboardType(.numbersAndPunctuation)
                            .font(.system(.body, design: .monospaced))
                    case .real:
                        TextField("Decimal", text: $realValueText)
                            .keyboardType(.decimalPad)
                            .font(.system(.body, design: .monospaced))
                    case .boolean:
                        Toggle(boolValue ? "YES (true)" : "NO (false)", isOn: $boolValue)
                    case .date:
                        DatePicker("Timestamp", selection: $dateValue)
                    case .data:
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Base64 Payload")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            TextEditor(text: $base64Text)
                                .frame(minHeight: 110)
                                .font(.system(.caption, design: .monospaced))
                            if let data = Data(base64Encoded: base64Text.trimmingCharacters(in: .whitespacesAndNewlines)) {
                                Text("Decoded size: \(data.count) bytes")
                                    .font(.caption2)
                                    .foregroundColor(.secondary)
                            } else if !base64Text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                                Text("Invalid Base64 string")
                                    .font(.caption2)
                                    .foregroundColor(.red)
                            }
                        }
                    case .dictionary:
                        Text("Converting to Dictionary will reset nested children if type changed.")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    case .array:
                        Text("Converting to Array will reset nested children if type changed.")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
            }
            .navigationBarTitle("Edit Entry", displayMode: .inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        presentationMode.wrappedValue.dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        saveChanges()
                    }
                    .disabled(!isValid)
                }
            }
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }

    private func saveChanges() {
        let updatedValue: PlistValue
        switch selectedType {
        case .dictionary:
            if case .dictionary = initialValue {
                updatedValue = initialValue
            } else {
                updatedValue = .dictionary([])
            }
        case .array:
            if case .array = initialValue {
                updatedValue = initialValue
            } else {
                updatedValue = .array([])
            }
        case .string:
            updatedValue = .string(stringValue)
        case .integer:
            updatedValue = .integer(Int64(intValueText.trimmingCharacters(in: .whitespaces)) ?? 0)
        case .real:
            updatedValue = .real(Double(realValueText.trimmingCharacters(in: .whitespaces)) ?? 0.0)
        case .boolean:
            updatedValue = .boolean(boolValue)
        case .date:
            updatedValue = .date(dateValue)
        case .data:
            let trimmed = base64Text.trimmingCharacters(in: .whitespacesAndNewlines)
            updatedValue = .data(Data(base64Encoded: trimmed) ?? Data())
        }

        let trimmedKey = initialKey != nil ? keyName.trimmingCharacters(in: .whitespacesAndNewlines) : nil
        onSave(trimmedKey, updatedValue)
        presentationMode.wrappedValue.dismiss()
    }
}
