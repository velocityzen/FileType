/// The rules for databases, for scientific data and for models of objects.
extension FormatRule {
    static let arr = FormatRule(.arr, "ARROW1\0\0")
    static let avro = FormatRule(.avro, "Obj\u{01}")
    static let ble = FormatRule(.ble, "BLENDER")
    static let dcm = FormatRule(.dcm, .text("DICM", at: 128))
    static let drc = FormatRule(.drc, "DRACO")
    /// The version of a drawing is a number from 1000 to 1050.
    static let dwg = FormatRule(
        .dwg,
        .any([
            .all(["AC10", .byte(digits("0"..."4"), at: 4), .byte(digits("0"..."9"), at: 5)]),
            "AC1050",
        ]))
    static let fbx = FormatRule(.fbx, "Kaydara FBX Binary  \0")
    static let glb = FormatRule(.glb, "glTF\u{02}\0\0\0")
    static let jmp = FormatRule(
        .jmp,
        .any([
            [
                0xFF, 0xFF, 0x00, 0x00, 0x07, 0x00, 0x00, 0x00, 0x04, 0x00, 0x00, 0x00, 0x01, 0x00,
                0x01, 0x00,
            ],
            [
                0x00, 0x00, 0xFF, 0xFF, 0x00, 0x00, 0x00, 0x07, 0x00, 0x00, 0x00, 0x04, 0x00, 0x01,
                0x00, 0x01,
            ],
        ]))
    static let parquet = FormatRule(.parquet, .any(["PAR1", "PARE"]))
    static let pcap = FormatRule(
        .pcap, .any([[0xD4, 0xC3, 0xB2, 0xA1], [0xA1, 0xB2, 0xC3, 0xD4]]))
    static let sav = FormatRule(.sav, .any(["$FL2", "$FL3"]))
    static let shp = FormatRule(
        .shp, .bytes([0x27, 0x0A] + Array(repeating: 0, count: 10), at: 2))
    static let skp = FormatRule(
        .skp, .bytes([0xFF, 0xFE, 0xFF, 0x0E] + utf16("SketchUp Model", .littleEndian), at: 0))
    static let sql = FormatRule(.sql, "SQLi")
    static let stl = FormatRule(.stl, "solid ")
}

/// Returns the bytes of a range of ASCII digits.
private func digits(_ range: ClosedRange<Unicode.Scalar>) -> ClosedRange<UInt8> {
    UInt8(ascii: range.lowerBound)...UInt8(ascii: range.upperBound)
}
