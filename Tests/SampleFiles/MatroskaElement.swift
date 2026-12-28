import Foundation

/// A part of a Matroska file.
package enum MatroskaElement: Hashable, Sendable {
    /// The list of the tracks.
    case tracks([Track])
    /// Unused space, with a number of bytes in its content.
    case void(count: Int)
    /// A part of the audio and the video.
    case cluster

    /// The kind of a track. The raw value is its number in the file.
    package enum Track: UInt8, CaseIterable, Sendable {
        case video = 1
        case audio = 2
        case logo = 16
        case subtitles = 17
    }

    /// The name of the element, its size and its content.
    package var bytes: Data {
        switch self {
            case .tracks(let tracks):
                Self.element([0x16, 0x54, 0xAE, 0x6B], tracks.reduce(Data()) { $0 + $1.bytes })
            case .void(let count): Self.element([0xEC], Data(count: count))
            // The content looks like a video track, but it is not in the list of the tracks
            case .cluster: Self.element([0x1F, 0x43, 0xB6, 0x75], Track.video.bytes)
        }
    }

    /// Returns a Matroska or WebM file.
    ///
    /// - Parameters:
    ///   - elements: The elements after the header.
    ///   - documentType: The document type, which is `matroska` or `webm`.
    ///   - rest: More bytes after them.
    package static func file(
        _ elements: [MatroskaElement],
        documentType: String = "matroska",
        rest: Data = Data()
    ) -> Data {
        element(
            [0x1A, 0x45, 0xDF, 0xA3],
            element([0x42, 0x82], Data(documentType.utf8), sizes: 1)
        )
            + element([0x18, 0x53, 0x80, 0x67], elements.reduce(Data()) { $0 + $1.bytes } + rest)
    }

    /// Returns an element with any name and content.
    ///
    /// - Parameters:
    ///   - name: The bytes of the name.
    ///   - content: The content.
    ///   - sizes: The number of bytes for the size, from 1 to 4.
    package static func element(_ name: [UInt8], _ content: Data, sizes: Int = 4) -> Data {
        // The bit before the size tells how many bytes the size has
        let size = UInt32(content.count) | 1 << (7 * sizes)
        return Data(name) + withUnsafeBytes(of: size.bigEndian) { Data($0.suffix(sizes)) } + content
    }
}

extension MatroskaElement.Track {
    /// The element of the track, with its number before its kind and its codec after it.
    package var bytes: Data {
        let content: [UInt8] = [0xD7, 0x81, 1, 0x83, 0x81, rawValue, 0x86, 0x81, 0x41]
        return MatroskaElement.element([0xAE], Data(content))
    }
}
