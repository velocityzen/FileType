import Foundation
import SampleFiles
import Testing

@testable import FileType

/// A file in which the bytes that decide its type come after the first 1,024 bytes.
struct LateFile: Sendable, CustomTestStringConvertible {
    let testDescription: String
    let type: FileTypeExtension
    let bytes: Data
}

extension LateFile {
    static let all = [
        LateFile(
            testDescription: "MP3 with a cover in its ID3 header",
            type: .mp3,
            bytes: Data("ID3".utf8) + [4, 0, 0, 0, 0, 0x10, 0] + padding(2_048)
                + [0xFF, 0xFB, 0x90, 0x64] + padding(400)
        ),
        LateFile(
            testDescription: "APNG with a color profile before its animation",
            type: .apng,
            bytes: Data([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A])
                + pngChunk("IHDR", padding(13)) + pngChunk("iCCP", padding(2_000))
                + pngChunk("acTL", padding(8)) + pngChunk("IDAT", padding(10))
        ),
        LateFile(
            testDescription: "DNG with its directory at the end",
            type: .dng,
            bytes: tiff(tag: 50_706)
        ),
        LateFile(
            testDescription: "big-endian DNG with its directory at the end",
            type: .dng,
            bytes: Data([0x4D, 0x4D, 0, 0x2A, 0, 0, 0x07, 0xD8]) + padding(2_000)
                + [0, 1, 0xC6, 0x12] + padding(10)
        ),
        LateFile(
            testDescription: "ARW with its directory at the end",
            type: .arw,
            bytes: sonyRaw()
        ),
        LateFile(
            testDescription: "WebM with unused space in its header",
            type: .webm,
            bytes: matroska("webm")
        ),
        LateFile(
            testDescription: "MKV with unused space in its header",
            type: .mkv,
            bytes: matroska("matroska")
        ),
        LateFile(
            testDescription: "MKA with its tracks after a long element",
            type: .mka,
            bytes: MatroskaElement.file([.void(count: 5_000), .tracks([.audio])])
        ),
        LateFile(
            testDescription: "MPD with a character that byte 1,024 cuts",
            type: .mpd,
            bytes: manifest(cutAt: 1_024)
        ),
        LateFile(
            testDescription: "SVG with its first element after a long comment",
            type: .svg,
            bytes: Data("<!-- \(String(repeating: "a", count: 5_000)) --><svg/>".utf8)
        ),
        LateFile(
            testDescription: "WMA with its stream after a long object",
            type: .wma,
            bytes: ASFObject.file([.other(count: 2_000), .audioStream])
        ),
        LateFile(
            testDescription: "WMV with its video stream after a long object",
            type: .wmv,
            bytes: ASFObject.file([.audioStream, .other(count: 2_000), .videoStream])
        ),
    ]

    private static func padding(_ count: Int) -> Data {
        Data(count: count)
    }

    private static func pngChunk(_ name: String, _ content: Data) -> Data {
        Data([0, 0, UInt8(content.count >> 8), UInt8(content.count & 0xFF)]) + Data(name.utf8)
            + content + padding(4)
    }

    /// A little-endian TIFF file with 2,000 bytes of pixels before a directory with one tag.
    private static func tiff(tag: UInt16) -> Data {
        Data([0x49, 0x49, 0x2A, 0, 0xD8, 0x07, 0, 0]) + padding(2_000)
            + [1, 0, UInt8(tag & 0xFF), UInt8(tag >> 8)] + padding(10)
    }

    /// A raw image from a Sony camera, with 2,000 bytes of pixels before a directory with two tags:
    /// the name of the company at offset 2,038, and the tag for printers.
    private static func sonyRaw() -> Data {
        let make: [UInt8] = [0x0F, 0x01, 2, 0, 5, 0, 0, 0, 0xF6, 0x07, 0, 0]
        let printImageMatching: [UInt8] = [0xA5, 0xC4, 7, 0, 0, 0, 0, 0, 0, 0, 0, 0]
        return Data([0x49, 0x49, 0x2A, 0, 0xD8, 0x07, 0, 0]) + padding(2_000)
            + [2, 0] + make + printImageMatching + padding(4) + Data("SONY\0".utf8)
    }

    /// An EBML header with 1,500 unused bytes before the document type.
    private static func matroska(_ documentType: String) -> Data {
        let void = Data([0xEC, 0x45, 0xDC]) + padding(1_500)
        let content =
            void + [0x42, 0x82, 0x80 | UInt8(documentType.utf8.count)]
            + Data(documentType.utf8)
        return Data([0x1A, 0x45, 0xDF, 0xA3])
            + [0x40 | UInt8(content.count >> 8), UInt8(content.count & 0xFF)] + content
    }

    /// An MPD manifest with a comment, in which a character of two bytes starts one byte before
    /// `offset`.
    private static func manifest(cutAt offset: Int) -> Data {
        let start = Data("<?xml version=\"1.0\"?><MPD><!--".utf8)
        return start + Data(repeating: 0x20, count: offset - 1 - start.count)
            + Data("é--></MPD>".utf8)
    }
}
