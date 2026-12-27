// Hegel runs on macOS and Linux only
#if os(macOS) || os(Linux)

    import Foundation
    import HegelTesting
    import SampleFiles
    import Testing

    @testable import FileType

    @Suite("ZIP properties", .hegel)
    struct ZipProperties {
        /// The type of an archive is the one that its entries say, for any other entries, any order
        /// and any comment.
        /// Safety. Model: the list of the parts that made the archive.
        @Test(.hegel(testCases: 2_000))
        func entriesDecideTheType() throws {
            try property(reaching: [
                "add-on", "type in mimetype", "type of the main part", "Android", "Java", "model",
                "only an archive",
            ]) { tc in
                // Few kinds of parts in one archive, so that the weaker ones decide too
                let kinds = try tc.draw(
                    .array(of: .int(in: 0...6), count: 1...3),
                    named: "kinds of parts"
                )
                let parts = try tc.draw(
                    .array(of: Self.part(of: kinds), count: 0...12),
                    named: "parts"
                )
                let comment = try tc.draw(Self.comment, named: "comment")

                let archive = ZipArchive(parts.map(\.entry), comment: Data(comment))
                let (event, expected) = Self.expected(parts)
                #expect(FileType.detect(in: archive.bytes)?.type == expected)
                try tc.event(event)
            }
        }

        /// One entry of an archive, by what it says about the archive.
        enum Part: Sendable {
            case mimeType(FileTypeExtension?, isDeflated: Bool)
            case contentTypes(FileTypeExtension?, isDeflated: Bool)
            case mozillaSignature
            case androidProgram(String)
            case javaManifest
            case model(String)
            case other(String, [UInt8])
        }

        private static func expected(_ parts: [Part]) -> (event: String, FileTypeExtension) {
            // Only the first entry with a name counts, also if its type is not known
            let mimeType = parts.compactMap(\.typeInMimetype).first ?? nil
            let mainPart = parts.compactMap(\.typeOfMainPart).first ?? nil
            let has = { (isPart: (Part) -> Bool) in parts.contains(where: isPart) }
            return if has({ if case .mozillaSignature = $0 { true } else { false } }) {
                ("add-on", .xpi)
            } else if let type = mimeType {
                ("type in mimetype", type)
            } else if let type = mainPart {
                ("type of the main part", type)
            } else if has({ if case .androidProgram = $0 { true } else { false } }) {
                ("Android", .apk)
            } else if has({ if case .javaManifest = $0 { true } else { false } }) {
                ("Java", .jar)
            } else if has({ if case .model = $0 { true } else { false } }) {
                ("model", .threemf)
            } else {
                ("only an archive", .zip)
            }
        }

        private static func part(of kinds: [Int]) -> Gen<Part> {
            Gen { tc in
                switch try tc.draw(.element(of: kinds)) {
                    case 0: .other(try tc.draw(otherName), try tc.draw(.bytes(count: 0...30)))
                    case 1: .model(try tc.draw(.element(of: ["3D/3dmodel.model", "3D/a/b.model"])))
                    case 2: .javaManifest
                    case 3:
                        .androidProgram(
                            try tc.draw(
                                .element(of: [
                                    "AndroidManifest.xml", "classes.dex", "classes2.dex",
                                    "classes10.dex",
                                ])
                            )
                        )
                    case 4:
                        .contentTypes(
                            try tc.draw(.optional(.element(of: officeTypes))),
                            isDeflated: try tc.draw(.bool())
                        )
                    case 5:
                        .mimeType(
                            try tc.draw(.optional(.element(of: documentTypes))),
                            isDeflated: try tc.draw(.bool())
                        )
                    default: .mozillaSignature
                }
            }
        }

        /// The types that have the entry `mimetype`.
        private static let documentTypes: [FileTypeExtension] = [
            .epub, .odt, .ott, .ods, .ots, .odp, .otp, .odg, .otg,
        ]

        /// The types that have the entry `[Content_Types].xml` with a main part.
        private static let officeTypes: [FileTypeExtension] = [
            .docx, .docm, .dotx, .dotm, .pptx, .pptm, .ppsx, .ppsm, .potx, .potm, .xlsx, .xlsm,
            .xltx, .xltm, .vsdx,
        ]

        /// Names that say nothing, and some of them are close to a name that does.
        private static let otherName = Gen<String>.oneOf(
            .element(of: [
                "", "/", "a/", "ä/ö.txt", "mimetype ", "MIMETYPE", "a/mimetype", "META-INF/",
                "META-INF/mozilla.sf", "meta-inf/manifest.mf", "classes.txt", "classesa.dex",
                "lib/classes.dex", "3D/", "3D/texture.png", "models/a.model",
            ]),
            Gen<String>.string(count: 0...20).map { "other/" + $0 }
        )

        /// Comments of each length, and some of them have the signature of the last record. In a
        /// comment of 65,534 bytes, one of these is a complete record that ends with the file. Such a
        /// file has two correct readings, so that length is not in the list.
        private static let comment = Gen<[UInt8]>.oneOf(
            .bytes(count: 0...40),
            Gen { tc in
                let count = try tc.draw(.element(of: [1, 21, 22, 490, 65_533, 65_535]))
                return (0..<count).map { [0x50, 0x4B, 0x05, 0x06][$0 % 4] }
            }
        )
    }

    extension ZipProperties.Part {
        /// The type that this part gives, `.some(nil)` if it is not known, or `nil` for other parts.
        fileprivate var typeInMimetype: FileTypeExtension?? {
            if case .mimeType(let type, _) = self { .some(type) } else { nil }
        }

        fileprivate var typeOfMainPart: FileTypeExtension?? {
            if case .contentTypes(let type, _) = self { .some(type) } else { nil }
        }

        private static func mime(of type: FileTypeExtension) -> String {
            FileType.all(for: type).first?.mime ?? ""
        }

        var entry: ZipArchive.Entry {
            switch self {
                case .mimeType(let type, let isDeflated):
                    ZipArchive.Entry(
                        "mimetype",
                        type.map(Self.mime) ?? "text/plain",
                        isDeflated: isDeflated
                    )
                case .contentTypes(let type, let isDeflated):
                    ZipArchive.Entry(
                        "[Content_Types].xml",
                        "<Types><Default Extension=\"xml\" ContentType=\"application/xml\"/>"
                            + (type.map {
                                "<Override PartName=\"/a.xml\" "
                                    + "ContentType=\"\(Self.mime(of: $0)).main+xml\"/>"
                            } ?? "") + "</Types>",
                        isDeflated: isDeflated
                    )
                case .mozillaSignature: ZipArchive.Entry("META-INF/mozilla.rsa")
                case .androidProgram(let name), .model(let name): ZipArchive.Entry(name)
                case .javaManifest: ZipArchive.Entry("META-INF/MANIFEST.MF")
                case .other(let name, let content): ZipArchive.Entry(name, Data(content))
            }
        }
    }

#endif
