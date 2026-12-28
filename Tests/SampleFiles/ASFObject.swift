import Foundation

/// An object in the header of an ASF file.
package enum ASFObject: Hashable, Sendable {
    case audioStream
    case videoStream
    /// A stream of commands, which is neither audio nor video.
    case commandStream
    /// Any other object, with a number of bytes in its content.
    case other(count: Int)

    /// The identifier of the object, its size and its content.
    package var bytes: Data {
        switch self {
            case .audioStream:
                Self.stream([
                    0x40, 0x9E, 0x69, 0xF8, 0x4D, 0x5B, 0xCF, 0x11,
                    0xA8, 0xFD, 0x00, 0x80, 0x5F, 0x5C, 0x44, 0x2B,
                ])
            case .videoStream:
                Self.stream([
                    0xC0, 0xEF, 0x19, 0xBC, 0x4D, 0x5B, 0xCF, 0x11,
                    0xA8, 0xFD, 0x00, 0x80, 0x5F, 0x5C, 0x44, 0x2B,
                ])
            case .commandStream:
                Self.stream([
                    0xC0, 0xCF, 0xDA, 0x59, 0xE6, 0x59, 0xD0, 0x11,
                    0xA3, 0xAC, 0x00, 0xA0, 0xC9, 0x03, 0x48, 0xF6,
                ])
            case .other(let count):
                Self.object(Data(repeating: 0xAB, count: 16), Data(count: count))
        }
    }

    /// Returns an ASF file that has only a header.
    ///
    /// - Parameters:
    ///   - objects: The objects of the header.
    ///   - rest: More bytes after them.
    package static func file(_ objects: [ASFObject], rest: Data = Data()) -> Data {
        let content = objects.reduce(Data()) { $0 + $1.bytes } + rest
        let identifier: [UInt8] = [
            0x30, 0x26, 0xB2, 0x75, 0x8E, 0x66, 0xCF, 0x11,
            0xA6, 0xD9, 0x00, 0xAA, 0x00, 0x62, 0xCE, 0x6C,
        ]
        return Data(identifier) + number(UInt64(30 + content.count))
            + number(UInt32(objects.count)) + [1, 2] + content
    }

    /// Returns the header of an object with any size, and without its content.
    package static func header(size: UInt64) -> Data {
        Data(repeating: 0xAB, count: 16) + number(size)
    }

    /// Returns an object that describes a stream.
    private static func stream(_ kind: [UInt8]) -> Data {
        let identifier: [UInt8] = [
            0x91, 0x07, 0xDC, 0xB7, 0xB7, 0xA9, 0xCF, 0x11,
            0x8E, 0xE6, 0x00, 0xC0, 0x0C, 0x20, 0x53, 0x65,
        ]
        return object(Data(identifier), Data(kind) + Data(count: 54))
    }

    private static func object(_ identifier: Data, _ content: Data) -> Data {
        identifier + number(UInt64(24 + content.count)) + content
    }

    private static func number(_ value: some FixedWidthInteger) -> Data {
        withUnsafeBytes(of: value.littleEndian) { Data($0) }
    }
}
