// Hegel runs on macOS and Linux only
#if os(macOS) || os(Linux)

    import Foundation
    import HegelTesting

    /// A change that damages a file.
    ///
    /// A position after the end of the file starts again at the first byte, so every position is
    /// valid.
    enum Damage: Sendable {
        /// Replaces bytes, for example a length with a much larger one.
        case overwrite(at: Int, with: [UInt8])
        /// Inserts new bytes.
        case insert([UInt8], at: Int)
        /// Removes bytes.
        case remove(at: Int, count: Int)
        /// Removes all bytes from a position to the end of the file.
        case cut(at: Int)
        /// Inserts a copy of bytes from another position, for example a header in the middle of
        /// text.
        case copy(from: Int, count: Int, to: Int)

        /// Lengths and offsets that often cause mistakes in a parser.
        private static let numbers: [[UInt8]] = [
            [0, 0, 0, 0], [0, 0, 0, 1], [1, 0, 0, 0], [0, 0, 0, 8], [8, 0, 0, 0],
            [255, 255, 255, 255], [127, 255, 255, 255], [255, 255, 255, 127],
        ]

        /// Returns a damaged copy of a file.
        func apply(to data: Data) -> Data {
            guard !data.isEmpty else {
                return data
            }
            var bytes = [UInt8](data)
            switch self {
                case .overwrite(let position, let values):
                    for (index, value) in values.enumerated() {
                        bytes[(position + index) % bytes.count] = value
                    }
                case .insert(let values, let position):
                    bytes.insert(contentsOf: values, at: position % bytes.count)
                case .remove(let position, let count):
                    let start = position % bytes.count
                    bytes.removeSubrange(start..<min(start + count, bytes.count))
                case .cut(let position):
                    bytes.removeSubrange((position % bytes.count)...)
                case .copy(let source, let count, let position):
                    let start = source % bytes.count
                    let copied = bytes[start..<min(start + count, bytes.count)]
                    bytes.insert(contentsOf: Array(copied), at: position % bytes.count)
            }
            return Data(bytes)
        }

        /// A generator for any kind of damage.
        static let any: Gen<Damage> = Gen { tc in
            // Most important bytes are at the start of a file. The second range is larger than most
            // samples, so it reaches the end of the file.
            let position = Gen<Int>.oneOf(.int(in: 0...300), .int(in: 0...100_000))
            let place = try tc.draw(position)
            switch try tc.draw(.int(in: 0...4)) {
                case 0:
                    let values = Gen<[UInt8]>.oneOf(.bytes(count: 1...4), .element(of: numbers))
                    return .overwrite(at: place, with: try tc.draw(values))
                case 1: return .insert(try tc.draw(.bytes(count: 1...9)), at: place)
                case 2: return .remove(at: place, count: try tc.draw(.int(in: 1...20)))
                case 3:
                    return .copy(
                        from: try tc.draw(position),
                        count: try tc.draw(.int(in: 1...600)),
                        to: place
                    )
                default: return .cut(at: place)
            }
        }
    }

#endif
