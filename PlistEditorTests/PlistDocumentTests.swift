import XCTest
@testable import PlistEditor

final class PlistDocumentTests: XCTestCase {
    func testXMLRoundTrip() throws {
        let sample = PlistNode(value: .dictionary([
            PlistEntry(key: "AppName", value: .string("PlistEditor")),
            PlistEntry(key: "BuildNumber", value: .integer(42)),
            PlistEntry(key: "Enabled", value: .boolean(true)),
            PlistEntry(key: "Ratio", value: .real(3.14)),
            PlistEntry(key: "Tags", value: .array([
                PlistNode(value: .string("ios14")),
                PlistNode(value: .string("swiftui"))
            ]))
        ]))

        let xmlData = try PlistCodec.encode(root: sample, format: .xml)
        let decoded = try PlistCodec.decode(data: xmlData)

        XCTAssertEqual(decoded.format, .xml)
        if case .dictionary(let entries) = decoded.root.value {
            XCTAssertEqual(entries.count, 5)
            XCTAssertEqual(entries.first(where: { $0.key == "Enabled" })?.value, .boolean(true))
            XCTAssertEqual(entries.first(where: { $0.key == "BuildNumber" })?.value, .integer(42))
        } else {
            XCTFail("Expected dictionary root")
        }
    }

    func testBinaryRoundTripAndFormatConversion() throws {
        let sample = PlistNode(value: .dictionary([
            PlistEntry(key: "BinaryFlag", value: .boolean(false)),
            PlistEntry(key: "Payload", value: .data(Data([0xDE, 0xAD, 0xBE, 0xEF])))
        ]))

        let binaryData = try PlistCodec.encode(root: sample, format: .binary)
        XCTAssertEqual(String(data: binaryData.prefix(6), encoding: .ascii), "bplist")

        let decodedBinary = try PlistCodec.decode(data: binaryData)
        XCTAssertEqual(decodedBinary.format, .binary)

        let convertedXML = try PlistCodec.encode(root: decodedBinary.root, format: .xml)
        let decodedXML = try PlistCodec.decode(data: convertedXML)
        XCTAssertEqual(decodedXML.format, .xml)
    }
}
