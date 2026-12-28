import Foundation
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
            bytes: tiff(tag: 50_341)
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
            testDescription: "MPD with a character that byte 1,024 cuts",
            type: .mpd,
            bytes: manifest(cutAt: 1_024)
        ),
        LateFile(
            testDescription: "ASF with a stream header after a long object",
            type: .asf,
            bytes: asf()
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

    /// An EBML header with 1,500 unused bytes before the document type.
    private static func matroska(_ documentType: String) -> Data {
        let void = Data([0xEC, 0x45, 0xDC]) + padding(1_500)
        let content =
            void + [0x42, 0x82, 0x80 | UInt8(documentType.utf8.count)]
            + Data(documentType.utf8)
        return Data([0x1A, 0x45, 0xDF, 0xA3])
            + [0x40 | UInt8(content.count >> 8), UInt8(content.count & 0xFF)] + content
    }

    /// An ASF header with an object of 2,000 bytes before the properties of an audio stream.
    private static func asf() -> Data {
        let start =
            Data([0x30, 0x26, 0xB2, 0x75, 0x8E, 0x66, 0xCF, 0x11, 0xA6, 0xD9]) + padding(20)
        let other = padding(16) + [0xE8, 0x07] + padding(6) + padding(2_000)
        let stream = Data([
            0x91, 0x07, 0xDC, 0xB7, 0xB7, 0xA9, 0xCF, 0x11,
            0x8E, 0xE6, 0x00, 0xC0, 0x0C, 0x20, 0x53, 0x65,
        ])
        let audio = Data([
            0x40, 0x9E, 0x69, 0xF8, 0x4D, 0x5B, 0xCF, 0x11,
            0xA8, 0xFD, 0x00, 0x80, 0x5F, 0x5C, 0x44, 0x2B,
        ])
        return start + other + stream + [0x28] + padding(7) + audio
    }

    /// An MPD manifest with a comment, in which a character of two bytes starts one byte before
    /// `offset`.
    private static func manifest(cutAt offset: Int) -> Data {
        let start = Data("<?xml version=\"1.0\"?><MPD><!--".utf8)
        return start + Data(repeating: 0x20, count: offset - 1 - start.count)
            + Data("é--></MPD>".utf8)
    }
}
