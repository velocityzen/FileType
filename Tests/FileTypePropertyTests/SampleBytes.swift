// Hegel runs on macOS and Linux only
#if os(macOS) || os(Linux)

    import Foundation
    import HegelTesting
    import SampleFiles

    @testable import FileType

    /// Random files for the property tests.
    enum SampleBytes {
        /// The number of bytes at the start of a fixture that are enough for most types.
        private static let startSize = 65_536

        /// The start of each fixture, with its name. If the start does not have the type of the
        /// fixture, this is the whole fixture.
        static let fixtures: [String: Data] = Dictionary(
            uniqueKeysWithValues: Fixtures.names.compactMap { name in
                // This copies the bytes, so that a sample is not a slice of a larger file
                (try? Fixtures.data(named: name)).map { file in
                    let start = Data(file.prefix(startSize))
                    let isEnough = FileType.detect(in: start) == FileType.detect(in: file)
                    return (name, isEnough ? start : Data(file))
                }
            }
        )

        private static let fixture = Gen<String>.element(of: fixtures.keys.sorted())

        /// Draws a file.
        ///
        /// It is a fixture that can have damage, a signature with random bytes after it, or only
        /// random bytes.
        static func draw(_ tc: TestCase) throws -> Data {
            switch try tc.draw(.int(in: 0...9), named: "kind") {
                case 0: return Data(try tc.draw(.bytes(count: 0...600), named: "bytes"))
                case 1...3:
                    let definition = try tc.draw(
                        .int(in: 0...FileTypeDefinition.all.count - 1),
                        named: "definition"
                    )
                    let start = try FileTypeDefinition.all[definition].signature.draw(tc)
                    return Data(start + (try tc.draw(.bytes(count: 0...40), named: "rest")))
                default: return try damagedFixture(tc)
            }
        }

        /// Draws a fixture and damages it up to four times.
        ///
        /// Some of these files have the start of one fixture and the rest of another.
        private static func damagedFixture(_ tc: TestCase) throws -> Data {
            var file = fixtures[try tc.draw(fixture, named: "fixture")] ?? Data()
            if try tc.draw(.bool(probability: 0.2), named: "is joined") {
                let rest = fixtures[try tc.draw(fixture, named: "goes on as")] ?? Data()
                let place = try tc.draw(.int(in: 0...600), named: "from")
                file = Data(file.prefix(place) + rest.dropFirst(place))
            }
            let damage = try tc.draw(.array(of: Damage.any, count: 0...4), named: "damage")
            return damage.reduce(file) { $1.apply(to: $0) }
        }
    }

#endif
