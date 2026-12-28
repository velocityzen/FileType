extension FileTypeDefinition {
    /// Databases, scientific data, drawings and 3D models.
    @ArrayBuilder<FileTypeDefinition> static var data: [FileTypeDefinition] {
        FileTypeDefinition(.sql, ext: "sqlite", mime: "application/x-sqlite3") {
            "SQLite format 3\0"
        }
        FileTypeDefinition(.parquet, ext: "parquet", mime: "application/vnd.apache.parquet") {
            AnyOf {
                "PAR1"
                "PARE"
            }
        }
        FileTypeDefinition(.avro, ext: "avro", mime: "application/avro") { "Obj\u{01}" }
        FileTypeDefinition(.arr, ext: "arrow", mime: "application/x-apache-arrow") { "ARROW1\0\0" }
        FileTypeDefinition(.ble, ext: "blend", mime: "application/x-blender") { "BLENDER" }
        FileTypeDefinition(.drc, ext: "drc", mime: "application/vnd.google.draco") { "DRACO" }
        // The version of a drawing is AC1000 to AC1050
        FileTypeDefinition(.dwg, ext: "dwg", mime: "image/vnd.dwg") {
            AnyOf {
                AllOf {
                    "AC10"
                    Byte(asciiDigits("0"..."4"), at: 4)
                    Byte(asciiDigits("0"..."9"), at: 5)
                }
                "AC1050"
            }
        }
        FileTypeDefinition(.fbx, ext: "fbx", mime: "application/x.autodesk.fbx") {
            "Kaydara FBX Binary  \0"
        }
        FileTypeDefinition(.glb, ext: "glb", mime: "model/gltf-binary") { "glTF\u{02}\0\0\0" }
        FileTypeDefinition(.jmp, ext: "jmp", mime: "application/x-jmp-data") {
            AnyOf {
                [
                    0xFF, 0xFF, 0x00, 0x00, 0x07, 0x00, 0x00, 0x00, 0x04, 0x00, 0x00, 0x00, 0x01,
                    0x00, 0x01, 0x00,
                ]
                [
                    0x00, 0x00, 0xFF, 0xFF, 0x00, 0x00, 0x00, 0x07, 0x00, 0x00, 0x00, 0x04, 0x00,
                    0x01, 0x00, 0x01,
                ]
            }
        }
        FileTypeDefinition(.pcap, ext: "pcap", mime: "application/vnd.tcpdump.pcap") {
            AnyOf {
                [0xD4, 0xC3, 0xB2, 0xA1]
                [0xA1, 0xB2, 0xC3, 0xD4]
                // With times in nanoseconds
                [0x4D, 0x3C, 0xB2, 0xA1]
                [0xA1, 0xB2, 0x3C, 0x4D]
            }
        }
        FileTypeDefinition(.sav, ext: "sav", mime: "application/x-spss-sav") {
            AnyOf {
                "$FL2"
                "$FL3"
            }
        }
        FileTypeDefinition(.shp, ext: "shp", mime: "application/x-esri-shape") {
            Binary([0x27, 0x0A] + Array(repeating: 0, count: 10), at: 2)
        }
        FileTypeDefinition(.skp, ext: "skp", mime: "application/vnd.sketchup.skp") {
            Binary(
                [0xFF, 0xFE, 0xFF, 0x0E] + utf16Bytes(of: "SketchUp Model", order: .littleEndian),
                at: 0
            )
        }
        FileTypeDefinition(.stl, ext: "stl", mime: "model/stl") { "solid " }
    }
}

/// Returns the ASCII codes for a range of digits.
private func asciiDigits(_ range: ClosedRange<Unicode.Scalar>) -> ClosedRange<UInt8> {
    UInt8(ascii: range.lowerBound)...UInt8(ascii: range.upperBound)
}
