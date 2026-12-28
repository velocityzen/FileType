import Foundation

/// A silent frame of an MP3 file.
///
/// The numbers for the bit rate and for the sample rate are positions in the lists of the MPEG
/// standard.
package struct MP3Frame: Sendable {
    /// The versions of MPEG, with their value in the header of a frame.
    package enum Version: UInt8, CaseIterable, Sendable {
        case version1 = 3
        case version2 = 2
        case version2_5 = 0
    }

    private let version: Version
    private let bitRate: Int
    private let sampleRate: Int
    private let isLonger: Bool

    /// Creates a frame.
    ///
    /// - Parameters:
    ///   - version: The version of MPEG.
    ///   - bitRate: A number from 1 to 14. The default is 128 kbit/s in version 1.
    ///   - sampleRate: A number from 0 to 2. The default is 44.1 kHz in version 1.
    ///   - isLonger: Whether the frame has one more byte.
    package init(
        _ version: Version = .version1,
        bitRate: Int = 9,
        sampleRate: Int = 0,
        isLonger: Bool = false
    ) {
        self.version = version
        self.bitRate = bitRate
        self.sampleRate = sampleRate
        self.isLonger = isLonger
    }

    /// The four bytes that identify the frame.
    package var header: Data {
        Data([
            0xFF, 0xE3 | version.rawValue << 3,
            UInt8(bitRate) << 4 | UInt8(sampleRate) << 2 | (isLonger ? 2 : 0), 0x64,
        ])
    }

    /// The number of bytes in the frame.
    package var size: Int {
        let bitRates =
            version == .version1
            ? [32, 40, 48, 56, 64, 80, 96, 112, 128, 160, 192, 224, 256, 320]
            : [8, 16, 24, 32, 40, 48, 56, 64, 80, 96, 112, 128, 144, 160]
        let (samples, sampleRates) =
            switch version {
                case .version1: (1_152.0, [44_100.0, 48_000, 32_000])
                case .version2: (576, [22_050, 24_000, 16_000])
                case .version2_5: (576, [11_025, 12_000, 8_000])
            }
        let seconds = samples / sampleRates[sampleRate]
        return Int(seconds * Double(bitRates[bitRate - 1]) * 125 + 1e-6) + (isLonger ? 1 : 0)
    }

    /// The bytes of the frame. All bytes after the header are zero.
    package var bytes: Data {
        header + Data(count: size - header.count)
    }
}
