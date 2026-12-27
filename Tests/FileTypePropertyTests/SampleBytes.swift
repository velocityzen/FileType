// Hegel runs on macOS and Linux only
#if os(macOS) || os(Linux)

    import Foundation
    import HegelTesting
    import SampleFiles

    @testable import FileType

    /// The files that the properties are about.
    enum SampleBytes {
        /// The most bytes that a sample has. Only a few formats need more, and those have a
        /// definition for the start of the file too.
        static let largestSize = 65_536

        /// The start of each fixture, with its name.
        static let fixtures: [String: Data] = Dictionary(
            uniqueKeysWithValues: Fixtures.names.compactMap { name in
                // The bytes are copied, so that a sample is not a slice of a larger file
                (try? Fixtures.data(named: name)).map { (name, Data($0.prefix(largestSize))) }
            }
        )

        private static let fixture = Gen<String>.element(of: fixtures.keys.sorted())

        /// Draws a fixture with or without damage, the signature of a definition with any bytes
        /// after it, or any bytes.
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

        /// Draws a fixture, or the start of one and the rest of another, and then up to four damages.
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
