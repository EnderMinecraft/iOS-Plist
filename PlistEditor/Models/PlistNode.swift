import Foundation
import SwiftUI
import UIKit

enum PlistValueType: String, CaseIterable, Identifiable {
    case dictionary = "Dictionary"
    case array = "Array"
    case string = "String"
    case integer = "Integer"
    case real = "Real"
    case boolean = "Boolean"
    case date = "Date"
    case data = "Data"

    var id: String { rawValue }

    var shortLabel: String {
        switch self {
        case .dictionary: return "Dict"
        case .array: return "Arr"
        case .string: return "Str"
        case .integer: return "Int"
        case .real: return "Real"
        case .boolean: return "Bool"
        case .date: return "Date"
        case .data: return "Data"
        }
    }

    var badgeColor: Color {
        switch self {
        case .dictionary: return Color.blue
        case .array: return Color.purple
        case .string: return Color.green
        case .integer: return Color.orange
        case .real: return Color.pink
        case .boolean: return Color(UIColor.systemIndigo)
        case .date: return Color(UIColor.systemTeal)
        case .data: return Color.gray
        }
    }

    var systemImage: String {
        switch self {
        case .dictionary: return "curlybraces"
        case .array: return "list.bullet.rectangle"
        case .string: return "textformat"
        case .integer: return "number"
        case .real: return "function"
        case .boolean: return "switch.2"
        case .date: return "calendar"
        case .data: return "doc.text.fill"
        }
    }
}

enum PlistValue: Equatable {
    case dictionary([PlistEntry])
    case array([PlistNode])
    case string(String)
    case integer(Int64)
    case real(Double)
    case boolean(Bool)
    case date(Date)
    case data(Data)

    var valueType: PlistValueType {
        switch self {
        case .dictionary: return .dictionary
        case .array: return .array
        case .string: return .string
        case .integer: return .integer
        case .real: return .real
        case .boolean: return .boolean
        case .date: return .date
        case .data: return .data
        }
    }

    var summary: String {
        switch self {
        case .dictionary(let entries):
            return entries.count == 1 ? "1 item" : "\(entries.count) items"
        case .array(let items):
            return items.count == 1 ? "1 item" : "\(items.count) items"
        case .string(let str):
            return str.isEmpty ? "(empty)" : str
        case .integer(let intVal):
            return String(intVal)
        case .real(let dblVal):
            return String(dblVal)
        case .boolean(let boolVal):
            return boolVal ? "YES" : "NO"
        case .date(let dateVal):
            let formatter = DateFormatter()
            formatter.dateStyle = .medium
            formatter.timeStyle = .short
            return formatter.string(from: dateVal)
        case .data(let raw):
            return "\(raw.count) bytes"
        }
    }

    static func defaultValue(for type: PlistValueType) -> PlistValue {
        switch type {
        case .dictionary: return .dictionary([])
        case .array: return .array([])
        case .string: return .string("")
        case .integer: return .integer(0)
        case .real: return .real(0.0)
        case .boolean: return .boolean(false)
        case .date: return .date(Date())
        case .data: return .data(Data())
        }
    }
}

struct PlistEntry: Identifiable, Equatable {
    let id: UUID
    var key: String
    var value: PlistValue

    init(id: UUID = UUID(), key: String, value: PlistValue) {
        self.id = id
        self.key = key
        self.value = value
    }
}

struct PlistNode: Identifiable, Equatable {
    let id: UUID
    var value: PlistValue

    init(id: UUID = UUID(), value: PlistValue) {
        self.id = id
        self.value = value
    }
}

enum PlistCodec {
    enum CodecError: LocalizedError {
        case unsupportedType(String)
        case invalidData

        var errorDescription: String? {
            switch self {
            case .unsupportedType(let desc):
                return "Unsupported property list value type: \(desc)"
            case .invalidData:
                return "The file is not a valid XML or Binary Property List."
            }
        }
    }

    static func decode(data: Data) throws -> (root: PlistNode, format: PropertyListSerialization.PropertyListFormat) {
        var format: PropertyListSerialization.PropertyListFormat = .xml
        let object = try PropertyListSerialization.propertyList(from: data, options: [], format: &format)
        let node = try convertToNode(object)
        return (node, format)
    }

    static func encode(root: PlistNode, format: PropertyListSerialization.PropertyListFormat) throws -> Data {
        let foundationObject = convertToFoundation(root.value)
        return try PropertyListSerialization.data(fromPropertyList: foundationObject, format: format, options: 0)
    }

    static func convertToNode(_ object: Any) throws -> PlistNode {
        if let dict = object as? [String: Any] {
            let sortedKeys = dict.keys.sorted { $0.localizedCaseInsensitiveCompare($1) == .orderedAscending }
            let entries = try sortedKeys.map { key -> PlistEntry in
                let child = try convertToNode(dict[key]!)
                return PlistEntry(key: key, value: child.value)
            }
            return PlistNode(value: .dictionary(entries))
        } else if let array = object as? [Any] {
            let nodes = try array.map { try convertToNode($0) }
            return PlistNode(value: .array(nodes))
        } else if let str = object as? String {
            return PlistNode(value: .string(str))
        } else if let date = object as? Date {
            return PlistNode(value: .date(date))
        } else if let raw = object as? Data {
            return PlistNode(value: .data(raw))
        } else if let num = object as? NSNumber {
            if CFGetTypeID(num) == CFBooleanGetTypeID() {
                return PlistNode(value: .boolean(num.boolValue))
            }
            let objCType = String(cString: num.objCType)
            if objCType == "f" || objCType == "d" {
                return PlistNode(value: .real(num.doubleValue))
            } else {
                return PlistNode(value: .integer(num.int64Value))
            }
        } else {
            throw CodecError.unsupportedType(String(describing: type(of: object)))
        }
    }

    static func convertToFoundation(_ value: PlistValue) -> Any {
        switch value {
        case .dictionary(let entries):
            var dict: [String: Any] = [:]
            for entry in entries {
                dict[entry.key] = convertToFoundation(entry.value)
            }
            return dict
        case .array(let nodes):
            return nodes.map { convertToFoundation($0.value) }
        case .string(let str):
            return str
        case .integer(let intVal):
            return NSNumber(value: intVal)
        case .real(let dblVal):
            return NSNumber(value: dblVal)
        case .boolean(let boolVal):
            return NSNumber(value: boolVal)
        case .date(let dateVal):
            return dateVal
        case .data(let raw):
            return raw
        }
    }
}
