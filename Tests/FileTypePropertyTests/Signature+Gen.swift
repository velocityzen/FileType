// Hegel runs on macOS and Linux only
#if os(macOS) || os(Linux)

    import HegelTesting

    @testable import FileType

    extension Signature {
        /// Draws bytes that match the signature.
        ///
        /// - Parameters:
        ///   - tc: The test case to draw from.
        ///   - other: The values for bytes that the signature does not describe. If the array is
        ///     too short, the other bytes are zero.
        func draw(_ tc: TestCase, over other: [UInt8] = []) throws -> [UInt8] {
            var bytes = other
            try place(in: &bytes, tc)
            return bytes
        }

        /// The bytes that each file with the signature has, with their offsets.
        ///
        /// The list does not include the parts of `any`, because a file needs only one of them.
        var necessaryBytes: [(bytes: [UInt8], offset: Int)] {
            switch self {
                case .bytes(let part, let offset): [(part, offset)]
                case .all(let parts): parts.flatMap(\.necessaryBytes)
                case .byte, .bits, .size, .any: []
            }
        }

        /// Writes bytes that match the signature into an array.
        private func place(in bytes: inout [UInt8], _ tc: TestCase) throws {
            switch self {
                case .bytes(let part, let offset): bytes.place(part, at: offset)
                case .byte(let range, let offset):
                    bytes.place([try tc.draw(.integer(in: range))], at: offset)
                case .bits(let value, let mask, let offset):
                    let other: UInt8 = try tc.draw(.integer())
                    bytes.place([value | other & ~mask], at: offset)
                case .size(let range): bytes.place([], at: range.lowerBound)
                case .all(let parts): for part in parts { try part.place(in: &bytes, tc) }
                case .any(let parts): try tc.draw(.element(of: parts)).place(in: &bytes, tc)
            }
        }
    }

    extension [UInt8] {
        /// Writes bytes at an offset. If the array is too short, it grows.
        fileprivate mutating func place(_ part: [UInt8], at offset: Int) {
            let missing = offset + part.count - count
            append(contentsOf: repeatElement(0, count: Swift.max(0, missing)))
            replaceSubrange(offset..<offset + part.count, with: part)
        }
    }

#endif
