import Bytes

/// The number of bytes after an ID3 header in which to look for MP3 audio.
let lateMP3SearchSize = 4_096

/// Returns a Boolean value that indicates whether a file has MP3 audio after some other bytes.
///
/// Some MP3 files have extra bytes between their ID3 header and their audio. Use this function only
/// for the content after an ID3 header, because the header makes it likely that audio follows.
///
/// Only a few bits identify the header of a frame, so other data can look like one. This function
/// looks for two frames in a row. The size of the first frame gives the place of the second one.
///
/// - Parameter content: The content of the file after its ID3 headers.
func hasLateMP3Audio(_ content: ByteSection) -> Result<Bool, ByteReaderError> {
    content.decode(at: 0, upTo: lateMP3SearchSize) { start in
        var position = 0
        // The first byte of a frame has all bits set
        while let offset = start.offset(of: 0xFF, from: position) {
            if let frame = start.mp3Frame(at: offset),
                let next = start.mp3Frame(at: offset + frame.size), next.isInStream(of: frame)
            {
                return true
            }
            position = offset + 1
        }
        return false
    }
}

/// The header of an MP3 frame.
///
/// These are the bits of the header, which has four bytes:
///
/// | Bits | Meaning |
/// | -- | -- |
/// | 11 | All bits are set. |
/// | 2 | The version of MPEG. The value 1 is not valid. |
/// | 2 | The layer. The value 1 is layer III, which is MP3. |
/// | 1 | Whether the frame has no checksum. |
/// | 4 | The bit rate, as the position in a list. |
/// | 2 | The sample rate, as the position in a list. The value 3 is not valid. |
/// | 1 | Whether the frame has one more byte. |
/// | 9 | Other information. |
private struct MP3FrameHeader {
    private let bits: UInt32
    /// The number of bytes in the frame, with its header.
    let size: Int

    init?(bits: UInt32) {
        let version = bits >> 19 & 0b11, bitRate = Int(bits >> 12 & 0xF),
            sampleRate = Int(bits >> 10 & 0b11)
        // The size is not known for the first bit rate in the list, and the last one is not valid
        guard bits & 0xFFE6_0000 == 0xFFE2_0000, version != 1, sampleRate != 3,
            (1...14).contains(bitRate)
        else {
            return nil
        }
        // Version 2 has half of the sample rates of version 1, and version 2.5 has a quarter
        let (isVersion1, divisor) = (version == 3, version == 3 ? 1 : version == 2 ? 2 : 4)
        let bitsPerSecond = 1_000 * (isVersion1 ? Self.bitRates1 : Self.bitRates2)[bitRate - 1]
        let samplesPerSecond = Self.sampleRates[sampleRate] / divisor
        // A frame has 1,152 samples in version 1, and 576 in the other versions
        let bytesPerFrame = (isVersion1 ? 1_152 : 576) / 8 * bitsPerSecond / samplesPerSecond

        self.bits = bits
        self.size = bytesPerFrame + Int(bits >> 9 & 1)
    }

    /// The bit rates of version 1, in kilobits per second.
    private static let bitRates1 = [
        32, 40, 48, 56, 64, 80, 96, 112, 128, 160, 192, 224, 256, 320,
    ]
    /// The bit rates of versions 2 and 2.5, in kilobits per second.
    private static let bitRates2 = [8, 16, 24, 32, 40, 48, 56, 64, 80, 96, 112, 128, 144, 160]
    /// The sample rates of version 1, in samples per second.
    private static let sampleRates = [44_100, 48_000, 32_000]

    /// Returns a Boolean value that indicates whether two frames can be in the same file.
    ///
    /// All frames of a file have the same version, layer and sample rate.
    func isInStream(of other: MP3FrameHeader) -> Bool {
        (bits ^ other.bits) & 0xFFFE_0C00 == 0
    }
}

extension RawSpan {
    /// Returns the header of the MP3 frame at an offset, or `nil` if there is none.
    fileprivate func mp3Frame(at offset: Int) -> MP3FrameHeader? {
        integer(UInt32.self, at: offset, order: .bigEndian).flatMap(MP3FrameHeader.init)
    }
}
