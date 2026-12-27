extension FormatRule {
    /// The rules for databases, for scientific data and for models of objects.
    @ListBuilder<FormatRule> static var data: [FormatRule] {
        FormatRule(.sql, ext: "sqlite", mime: "application/x-sqlite3", signature: "SQLi")
        FormatRule(
            .parquet,
            ext: "parquet",
            mime: "application/vnd.apache.parquet",
            signature: .any(["PAR1", "PARE"])
        )
        FormatRule(.avro, ext: "avro", mime: "application/avro", signature: "Obj\u{01}")
        FormatRule(.arr, ext: "arrow", mime: "application/x-apache-arrow", signature: "ARROW1\0\0")
        FormatRule(.ble, ext: "blend", mime: "application/x-blender", signature: "BLENDER")
        FormatRule(.drc, ext: "drc", mime: "application/vnd.google.draco", signature: "DRACO")
        // The version of a drawing is a number from 1000 to 1050
        FormatRule(
            .dwg,
            ext: "dwg",
            mime: "image/vnd.dwg",
            signature: .any([
                .all(["AC10", .byte(digits("0"..."4"), at: 4), .byte(digits("0"..."9"), at: 5)]),
                "AC1050",
            ])
        )
        FormatRule(
            .fbx,
            ext: "fbx",
            mime: "application/x.autodesk.fbx",
            signature: "Kaydara FBX Binary  \0"
        )
        FormatRule(.glb, ext: "glb", mime: "model/gltf-binary", signature: "glTF\u{02}\0\0\0")
        FormatRule(
            .jmp,
            ext: "jmp",
            mime: "application/x-jmp-data",
            signature: .any([
                [
                    0xFF, 0xFF, 0x00, 0x00, 0x07, 0x00, 0x00, 0x00, 0x04, 0x00, 0x00, 0x00, 0x01,
                    0x00,
                    0x01, 0x00,
                ],
                [
                    0x00, 0x00, 0xFF, 0xFF, 0x00, 0x00, 0x00, 0x07, 0x00, 0x00, 0x00, 0x04, 0x00,
                    0x01,
                    0x00, 0x01,
                ],
            ])
        )
        FormatRule(
            .pcap,
            ext: "pcap",
            mime: "application/vnd.tcpdump.pcap",
            signature: .any([[0xD4, 0xC3, 0xB2, 0xA1], [0xA1, 0xB2, 0xC3, 0xD4]])
        )
        FormatRule(
            .sav,
            ext: "sav",
            mime: "application/x-spss-sav",
            signature: .any(["$FL2", "$FL3"])
        )
        FormatRule(
            .shp,
            ext: "shp",
            mime: "application/x-esri-shape",
            signature: .bytes([0x27, 0x0A] + Array(repeating: 0, count: 10), at: 2)
        )
        FormatRule(
            .skp,
            ext: "skp",
            mime: "application/vnd.sketchup.skp",
            signature: .bytes(
                [0xFF, 0xFE, 0xFF, 0x0E] + utf16("SketchUp Model", .littleEndian),
                at: 0
            )
        )
        FormatRule(.stl, ext: "stl", mime: "model/stl", signature: "solid ")
    }
}

/// Returns the bytes of a range of ASCII digits.
private func digits(_ range: ClosedRange<Unicode.Scalar>) -> ClosedRange<UInt8> {
    UInt8(ascii: range.lowerBound)...UInt8(ascii: range.upperBound)
}
