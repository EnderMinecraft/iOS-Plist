import SwiftUI

struct AddItemSheet: View {
    @Environment(\.presentationMode) private var presentationMode

    let requiresKey: Bool
    let existingKeys: Set<String>
    let onAdd: (String?, PlistValue) -> Void

    @State private var keyName: String = ""
    @State private var selectedType: PlistValueType = .string
    @State private var stringValue: String = ""
    @State private var intValueText: String = "0"
    @State private var realValueText: String = "0.0"
    @State private var boolValue: Bool = false
    @State private var dateValue: Date = Date()
    @State private var base64Text: String = ""

    private var duplicateKeyError: Bool {
        requiresKey && existingKeys.contains(keyName.trimmingCharacters(in: .whitespacesAndNewlines))
    }

    private var isValid: Bool {
        if requiresKey {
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
                if requiresKey {
                    Section(header: Text("Key")) {
                        TextField("Enter key name", text: $keyName)
                            .autocapitalization(.none)
                            .disableAutocorrection(true)

                        if duplicateKeyError {
                            Text("A key with this name already exists.")
                                .font(.caption)
                                .foregroundColor(.red)
                        }
                    }
                }

                Section(header: Text("Type")) {
                    Picker("Value Type", selection: $selectedType) {
                        ForEach(PlistValueType.allCases) { type in
                            HStack {
                                Image(systemName: type.systemImage)
                                Text(type.rawValue)
                            }
                            .tag(type)
                        }
                    }
                }

                if selectedType != .dictionary && selectedType != .array {
                    Section(header: Text("Initial Value")) {
                        valueInputView
                    }
                }
            }
            .navigationBarTitle("Add Entry", displayMode: .inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        presentationMode.wrappedValue.dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") {
                        commitAdd()
                    }
                    .disabled(!isValid)
                }
            }
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }

    @ViewBuilder
    private var valueInputView: some View {
        switch selectedType {
        case .string:
            TextField("Value", text: $stringValue)
                .autocapitalization(.none)
        case .integer:
            TextField("0", text: $intValueText)
                .keyboardType(.numbersAndPunctuation)
        case .real:
            TextField("0.0", text: $realValueText)
                .keyboardType(.decimalPad)
        case .boolean:
            Toggle("Enabled", isOn: $boolValue)
        case .date:
            DatePicker("Date", selection: $dateValue)
        case .data:
            TextField("Base64 encoded data (optional)", text: $base64Text)
                .autocapitalization(.none)
                .disableAutocorrection(true)
        case .dictionary, .array:
            EmptyView()
        }
    }

    private func commitAdd() {
        let value: PlistValue
        switch selectedType {
        case .dictionary:
            value = .dictionary([])
        case .array:
            value = .array([])
        case .string:
            value = .string(stringValue)
        case .integer:
            value = .integer(Int64(intValueText.trimmingCharacters(in: .whitespaces)) ?? 0)
        case .real:
            value = .real(Double(realValueText.trimmingCharacters(in: .whitespaces)) ?? 0.0)
        case .boolean:
            value = .boolean(boolValue)
        case .date:
            value = .date(dateValue)
        case .data:
            let trimmed = base64Text.trimmingCharacters(in: .whitespacesAndNewlines)
            value = .data(Data(base64Encoded: trimmed) ?? Data())
        }

        let trimmedKey = requiresKey ? keyName.trimmingCharacters(in: .whitespacesAndNewlines) : nil
        onAdd(trimmedKey, value)
        presentationMode.wrappedValue.dismiss()
    }
}
