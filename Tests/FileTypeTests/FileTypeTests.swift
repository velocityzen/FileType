import Foundation
import SampleFiles
import Testing

#if canImport(UniformTypeIdentifiers)
    import UniformTypeIdentifiers
#endif

@testable import FileType

struct DetectionCase: Sendable, CustomStringConvertible {
    let fixtureName: String
    let expectedType: FileTypeExtension

    var description: String {
        "\(fixtureName) -> \(expectedType)"
    }
}

private let specialDetectionCases: [DetectionCase] = [
    DetectionCase(fixtureName: "fixture-v7.tar", expectedType: .tar),
    DetectionCase(fixtureName: "fixture-spaces.tar", expectedType: .tar),
    DetectionCase(fixtureName: "fixture.tar.Z", expectedType: .Z),
    DetectionCase(fixtureName: "fixture.tar.gz", expectedType: .gz),
    DetectionCase(fixtureName: "fixture.tar.lz", expectedType: .lz),
    DetectionCase(fixtureName: "fixture.tar.xz", expectedType: .xz),
    DetectionCase(fixtureName: "fixture-udbz.dmg", expectedType: .dmg),
    DetectionCase(fixtureName: "fixture-udro.dmg", expectedType: .dmg),
    DetectionCase(fixtureName: "fixture-ulfo.dmg", expectedType: .dmg),
    DetectionCase(fixtureName: "fixture-ulmo.dmg", expectedType: .dmg),
    DetectionCase(fixtureName: "fixture-sv7.mpc", expectedType: .mpc),
    DetectionCase(fixtureName: "fixture-sv8.mpc", expectedType: .mpc),
    DetectionCase(fixtureName: "fixture-big-endian.tif", expectedType: .tif),
    DetectionCase(fixtureName: "fixture-bali.tif", expectedType: .tif),
    DetectionCase(fixtureName: "fixture-little-endian.tif", expectedType: .tif),
    DetectionCase(fixtureName: "fixture-aiff.aif", expectedType: .aif),
    DetectionCase(fixtureName: "fixture-monkeysaudio.ape", expectedType: .ape),
    DetectionCase(fixtureName: "fixture-big-endian.mie", expectedType: .mie),
    DetectionCase(fixtureName: "fixture-little-endian.mie", expectedType: .mie),
    DetectionCase(fixtureName: "fixture2.nef", expectedType: .nef),
    DetectionCase(fixtureName: "fixture3.nef", expectedType: .nef),
    DetectionCase(fixtureName: "fixture4.nef", expectedType: .nef),
    DetectionCase(fixtureName: "fixture-nikon-d200.nef", expectedType: .nef),
    DetectionCase(fixtureName: "fixture2.dng", expectedType: .dng),
    DetectionCase(fixtureName: "fixture-pentax-k20d.dng", expectedType: .dng),
    DetectionCase(fixtureName: "fixture2.arw", expectedType: .arw),
    DetectionCase(fixtureName: "fixture3.arw", expectedType: .arw),
    DetectionCase(fixtureName: "fixture4.arw", expectedType: .arw),
    DetectionCase(fixtureName: "fixture5.arw", expectedType: .arw),
    DetectionCase(fixtureName: "fixture-olympus-e-pm1.orf", expectedType: .orf),
    DetectionCase(fixtureName: "fixture-olympus-e-10.orf", expectedType: .orf),
    DetectionCase(fixtureName: "fixture-unknown-ogg.ogx", expectedType: .ogx),
    DetectionCase(fixtureName: "fixture-otto.woff", expectedType: .woff),
    DetectionCase(fixtureName: "fixture-otto.woff2", expectedType: .woff2),
    DetectionCase(fixtureName: "fixture-mjpeg.mov", expectedType: .mov),
    DetectionCase(fixtureName: "fixture-moov.mov", expectedType: .mov),
    DetectionCase(fixtureName: "fixture-yuv420-8bit.avif", expectedType: .avif),
    DetectionCase(fixtureName: "fixture-sequence.avif", expectedType: .avif),
    DetectionCase(fixtureName: "fixture-mif1.heic", expectedType: .heic),
    DetectionCase(fixtureName: "fixture-msf1.heic", expectedType: .heic),
    DetectionCase(fixtureName: "fixture-heic.heic", expectedType: .heic),
    DetectionCase(fixtureName: "fixture2.3gp", expectedType: .threegp),
    DetectionCase(fixtureName: "fixture-imovie.mp4", expectedType: .mp4),
    DetectionCase(fixtureName: "fixture-isom.mp4", expectedType: .mp4),
    DetectionCase(fixtureName: "fixture-isomv2.mp4", expectedType: .mp4),
    DetectionCase(fixtureName: "fixture-mp4v2.mp4", expectedType: .mp4),
    DetectionCase(fixtureName: "fixture-dash.mp4", expectedType: .mp4),
    DetectionCase(fixtureName: "fixture2.mpg", expectedType: .mpg),
    DetectionCase(fixtureName: "fixture.ps.mpg", expectedType: .mpg),
    DetectionCase(fixtureName: "fixture.sub.mpg", expectedType: .mpg),
    DetectionCase(fixtureName: "fixture-itxt.png", expectedType: .png),
    DetectionCase(fixtureName: "fixture-0x20001.eot", expectedType: .eot),
    DetectionCase(fixtureName: "fixture-adts-mpeg2.aac", expectedType: .aac),
    DetectionCase(fixtureName: "fixture-adts-mpeg4.aac", expectedType: .aac),
    DetectionCase(fixtureName: "fixture-adts-mpeg4-2.aac", expectedType: .aac),
    DetectionCase(fixtureName: "fixture-rf64.wav", expectedType: .wav),
    DetectionCase(fixtureName: "fixture-bad-offset.mp3", expectedType: .mp3),
    DetectionCase(fixtureName: "fixture-bad-offset-10.mp3", expectedType: .mp3),
    DetectionCase(fixtureName: "fixture-id3v2.aac", expectedType: .aac),
    DetectionCase(fixtureName: "fixture-id3v2.flac", expectedType: .flac),
    DetectionCase(fixtureName: "fixture-mp2l3.mp3", expectedType: .mp3),
    DetectionCase(fixtureName: "fixture-ffe3.mp3", expectedType: .mp3),
    DetectionCase(fixtureName: "fixture-mpa.mp2", expectedType: .mp2),
    DetectionCase(fixtureName: "fixture-office365.docx", expectedType: .docx),
    DetectionCase(fixtureName: "fixture-office365.pptx", expectedType: .pptx),
    DetectionCase(fixtureName: "fixture-office365.xlsx", expectedType: .xlsx),
    DetectionCase(fixtureName: "fixture-unsigned-descriptor.docm", expectedType: .docm),
    DetectionCase(fixtureName: "fixture2.docx", expectedType: .docx),
    DetectionCase(fixtureName: "fixture2.pptx", expectedType: .pptx),
    DetectionCase(fixtureName: "fixture2.xlsx", expectedType: .xlsx),
    DetectionCase(fixtureName: "fixture2.eps", expectedType: .eps),
    DetectionCase(fixtureName: "fixture-utf8-bom.xml", expectedType: .xml),
    DetectionCase(fixtureName: "fixture-entities.svg", expectedType: .svg),
    DetectionCase(fixtureName: "fixture-utf16-be-bom.xml", expectedType: .xml),
    DetectionCase(fixtureName: "fixture-utf16-le-bom.xml", expectedType: .xml),
    DetectionCase(fixtureName: "fixture-raw.mts", expectedType: .mts),
    DetectionCase(fixtureName: "fixture-bdav.mts", expectedType: .mts),
    DetectionCase(fixtureName: "fixture-audio-first.wmv", expectedType: .wmv),
    DetectionCase(fixtureName: "fixture2.jxl", expectedType: .jxl),
    DetectionCase(fixtureName: "fixture.msi.cfb", expectedType: .cfb),
    DetectionCase(fixtureName: "fixture.xls.cfb", expectedType: .cfb),
    DetectionCase(fixtureName: "fixture.doc.cfb", expectedType: .cfb),
    DetectionCase(fixtureName: "fixture.ppt.cfb", expectedType: .cfb),
    DetectionCase(fixtureName: "fixture-2.doc.cfb", expectedType: .cfb),
    DetectionCase(fixtureName: "fixture.msi", expectedType: .cfb),
    DetectionCase(fixtureName: "fixture-doc.msi", expectedType: .cfb),
    DetectionCase(fixtureName: "fixture-ppt.msi", expectedType: .cfb),
    DetectionCase(fixtureName: "fixture-xls.msi", expectedType: .cfb),
    DetectionCase(fixtureName: "fixture-password-protected.xls", expectedType: .cfb),
    DetectionCase(fixtureName: "fixture2.mkv", expectedType: .mkv),
    DetectionCase(fixtureName: "fixture-corrupt.mkv", expectedType: .mkv),
    DetectionCase(fixtureName: "fixture-corrupt.png", expectedType: .png),
    DetectionCase(fixtureName: "fixture-null.webm", expectedType: .webm),
    DetectionCase(fixtureName: "fixture-without-pdf-compatibility.ai", expectedType: .ai),
    DetectionCase(fixtureName: "fixture-adobe-illustrator.pdf", expectedType: .pdf),
    DetectionCase(fixtureName: "fixture-smallest.pdf", expectedType: .pdf),
    DetectionCase(fixtureName: "fixture-fast-web.pdf", expectedType: .pdf),
    DetectionCase(fixtureName: "fixture-printed.pdf", expectedType: .pdf),
    DetectionCase(fixtureName: "fixture-crlf.epub", expectedType: .epub),
    DetectionCase(fixtureName: "fixture-Leica-M10.dng", expectedType: .dng),
    DetectionCase(fixtureName: "fixture-sony-zv-e10.arw", expectedType: .arw),
    DetectionCase(fixtureName: "fixture-2.m4v", expectedType: .m4v),
    DetectionCase(fixtureName: "fixture-babys-songbook.m4b.m4a", expectedType: .m4a),
    DetectionCase(fixtureName: "fixture-pax.tar", expectedType: .tar),
    DetectionCase(fixtureName: "fixture.tar.zst", expectedType: .zst),
    DetectionCase(fixtureName: "fixture-minimal.pdf", expectedType: .pdf),
    DetectionCase(fixtureName: "fixture-big-endian.pcap", expectedType: .pcap),
    DetectionCase(fixtureName: "fixture-little-endian.pcap", expectedType: .pcap),
    DetectionCase(fixtureName: "fixture-normal.jls", expectedType: .jls),
    DetectionCase(fixtureName: "fixture-hp1.jls", expectedType: .jls),
    DetectionCase(fixtureName: "fixture-hp2.jls", expectedType: .jls),
    DetectionCase(fixtureName: "fixture-hp3.jls", expectedType: .jls),
    DetectionCase(fixtureName: "fixture-ascii.cpio", expectedType: .cpio),
    DetectionCase(fixtureName: "fixture-bin.cpio", expectedType: .cpio),
    DetectionCase(fixtureName: "fixture-newc.cpio", expectedType: .cpio),
    DetectionCase(fixtureName: "fixture-crc.cpio", expectedType: .cpio),
    DetectionCase(fixtureName: "fixture-vsdx.vsdx", expectedType: .vsdx),
    DetectionCase(fixtureName: "fixture-vstx.vsdx", expectedType: .vsdx),
    DetectionCase(fixtureName: "fixture-vtt-linebreak.vtt", expectedType: .vtt),
    DetectionCase(fixtureName: "fixture-vtt-space.vtt", expectedType: .vtt),
    DetectionCase(fixtureName: "fixture-vtt-tab.vtt", expectedType: .vtt),
    DetectionCase(fixtureName: "fixture-vtt-eof.vtt", expectedType: .vtt),
    DetectionCase(fixtureName: "fixture-realmedia-audio.rm", expectedType: .rm),
    DetectionCase(fixtureName: "fixture-realmedia-video.rm", expectedType: .rm),
    DetectionCase(fixtureName: "fixture-win2000.reg", expectedType: .reg),
    DetectionCase(fixtureName: "fixture-win95.reg", expectedType: .reg),
    DetectionCase(fixtureName: "fixture-unicode-tests.dat", expectedType: .dat),
    DetectionCase(fixtureName: "fixture-sample.pst", expectedType: .pst),
    DetectionCase(fixtureName: "fixture-cube_pc.drc", expectedType: .drc),
    DetectionCase(fixtureName: "fixture-line-weights.dwg", expectedType: .dwg),
    DetectionCase(fixtureName: "fixture-arm64.macho", expectedType: .macho),
    DetectionCase(fixtureName: "fixture-x86_64.macho", expectedType: .macho),
    DetectionCase(fixtureName: "fixture-i386.macho", expectedType: .macho),
    DetectionCase(fixtureName: "fixture-ppc7400.macho", expectedType: .macho),
    DetectionCase(fixtureName: "fixture-fat-binary.macho", expectedType: .macho),
    DetectionCase(fixtureName: "fixture2.asar", expectedType: .asar),
    DetectionCase(fixtureName: "fixture2.zip", expectedType: .zip),
    DetectionCase(fixtureName: "fixture-complete.key", expectedType: .key),
    DetectionCase(fixtureName: "fixture-complete.numbers", expectedType: .numbers),
    DetectionCase(fixtureName: "fixture-complete.pages", expectedType: .pages),
    DetectionCase(fixtureName: "fixture-table.pages", expectedType: .pages),
]

/// Samples that contain the start of an archive, but not the list of its entries. Without this
/// list, the library can see only that they are ZIP archives.
private let samplesOfCutArchives = ["fixture.key", "fixture.numbers", "fixture.pages"]

private let baselineDetectionCases: [DetectionCase] = FileTypeExtension.allCases.compactMap {
    fileTypeExtension in
    guard let fileType = FileType.all(for: fileTypeExtension).first else {
        return nil
    }

    let fixtureName = "fixture.\(fileType.ext)"
    guard Fixtures.exists(named: fixtureName), !samplesOfCutArchives.contains(fixtureName) else {
        return nil
    }

    return DetectionCase(fixtureName: fixtureName, expectedType: fileTypeExtension)
}

@Suite("FileType")
struct FileTypeTests {
    @Test("detects baseline fixtures", arguments: baselineDetectionCases)
    func detectsBaselineFixture(_ detectionCase: DetectionCase) throws {
        let data = try Fixtures.data(named: detectionCase.fixtureName)
        #expect(FileType.detect(in: data)?.type == detectionCase.expectedType)
    }

    @Test("detects special-case fixtures", arguments: specialDetectionCases)
    func detectsSpecialFixture(_ detectionCase: DetectionCase) throws {
        let data = try Fixtures.data(named: detectionCase.fixtureName)
        #expect(FileType.detect(in: data)?.type == detectionCase.expectedType)
    }

    @Test(
        "a document without the list of its entries is an archive",
        arguments: samplesOfCutArchives
    )
    func detectsCutArchive(name: String) throws {
        #expect(try FileType.detect(in: Fixtures.data(named: name))?.type == .zip)
    }

    @Test("covers every public file type")
    func coversEveryPublicFileType() {
        let coveredTypes = Set((baselineDetectionCases + specialDetectionCases).map(\.expectedType))
        #expect(coveredTypes == Set(FileTypeExtension.allCases))
    }

    @Test(
        "defines every type, and each type with one extension",
        arguments: FileTypeExtension.allCases
    )
    func definesEveryType(_ type: FileTypeExtension) {
        #expect(Set(FileType.all(for: type).map(\.ext)).count == 1)
    }

    @Test("returns deterministic metadata ordering")
    func returnsDeterministicMetadataOrdering() {
        let allHEICTypes = FileType.all(for: .heic)
        #expect(
            allHEICTypes.map(\.mime) == [
                "image/heic",
                "image/heic-sequence",
                "image/heif",
                "image/heif-sequence",
            ]
        )
    }

    @Test("an extension alone gives the most general type")
    func extensionGivesTheMostGeneralType() {
        #expect(FileType.mostGeneralType(withExtension: "mpg")?.mime == "video/mpeg")
        #expect(FileType.mostGeneralType(withExtension: "heic")?.mime == "image/heif")
        #expect(FileType.mostGeneralType(withExtension: "7z")?.type == .sevenz)
        #expect(FileType.mostGeneralType(withExtension: "unknown") == nil)
    }

    @Test("exposes canonical extensions for public enum cases")
    func exposesCanonicalExtensions() {
        #expect(FileTypeExtension.threegp.canonicalFileExtension == "3gp")
        #expect(FileTypeExtension.sevenz.canonicalFileExtension == "7z")
        #expect(FileTypeExtension.ble.canonicalFileExtension == "blend")
        #expect(FileTypeExtension.heic.canonicalFileExtension == "heic")
    }

    @Test("derives mime groups from the major mime type")
    func derivesMIMEGroups() {
        #expect(FileType.all(for: .jpg).first?.mimeGroup == .image)
        #expect(FileType.all(for: .mp3).first?.mimeGroup == .audio)
        #expect(FileType.all(for: .woff).first?.mimeGroup == .font)
        #expect(FileType.all(for: .glb).first?.mimeGroup == .model)
        #expect(FileType.all(for: .ics).first?.mimeGroup == .text)
        #expect(FileType.all(for: .mp4).first?.mimeGroup == .video)
    }

    @Test("returns grouped metadata and requirements")
    func returnsGroupedMetadataAndRequirements() {
        let imageTypes = FileType.all(for: .image)
        #expect(!imageTypes.isEmpty)
        #expect(imageTypes.allSatisfy { $0.mimeGroup == .image })
        #expect(FileType.all(for: .audio).allSatisfy { $0.mimeGroup == .audio })
        #expect(FileType.dataRequirement(for: .application) == .fullFile)
        #expect(FileType.minimumPrefixBytes(for: .image) > 0)
    }

    @Test("reports prefix requirements for simple signatures")
    func reportsPrefixRequirementsForSimpleSignatures() {
        #expect(FileType.minimumPrefixBytes(for: .ac3) == 2)
        #expect(FileType.minimumPrefixBytes(for: .zip) == 4)
        #expect(FileType.minimumPrefixBytes(for: [.ac3, .zip, .cab]) == 4)
        #expect(FileType.dataRequirement(for: .cab) == .prefix(4))
        #expect(FileType.dataRequirement(for: [.ac3, .cab]) == .prefix(4))
    }

    @Test(
        "states a prefix that shows also the more exact types",
        arguments: [
            // The list of compatible brands can show an image
            (.mp4, .prefix(256)), (.heic, .prefix(256)),
            // JPEG-LS, a Debian package and an EPS image have more bytes in their signatures
            (.jpg, .prefix(4)), (.ar, .prefix(21)), (.ps, .prefix(20)),
            // A streaming manifest is an XML file
            (.xml, .prefix(16_384)), (.svg, .prefix(16_384)),
            // Only the full file excludes a document, a raw image and an Illustrator document
            (.zip, .fullFile), (.tif, .fullFile), (.pdf, .fullFile),
            // The end of the file shows whether it is an Apple disk image
            (.bz2, .fullFile), (.xz, .fullFile), (.iso, .prefix(32_774)),
            // Any bytes can come before these types, so they are not related to other types
            (.icc, .prefix(40)), (.tar, .prefix(512)),
            // An animation comes after the signature, and MP3 audio can start late
            (.png, .fullFile), (.mp3, .prefix(4_096)),
        ] as [(FileTypeExtension, FileTypeDataRequirement)]
    )
    func includesMoreExactTypes(type: FileTypeExtension, requirement: FileTypeDataRequirement) {
        #expect(FileType.dataRequirement(for: type) == requirement)
    }

    @Test("reports full-file requirements for container scans")
    func reportsFullFileRequirementsForContainerScans() {
        #expect(FileType.minimumPrefixBytes(for: .docx) == 4)
        #expect(FileType.dataRequirement(for: .docx) == .fullFile)
        #expect(FileType.dataRequirement(for: .asar) == .fullFile)
        #expect(FileType.dataRequirement(for: [.ac3, .docx]) == .fullFile)
    }

    @Test("states a prefix only if it is enough", arguments: Fixtures.names)
    func statesASufficientPrefix(name: String) throws {
        let data = try Fixtures.data(named: name)
        // For a file with an ID3 header, the prefix is not enough
        guard let type = FileType.detect(in: data), !data.starts(with: Data("ID3".utf8)),
            case .prefix(let count) = FileType.dataRequirement(for: type.type)
        else {
            return
        }
        #expect(FileType.detect(in: data.prefix(count)) == type)
    }

    @Test("a stated prefix never gives the type of another file", arguments: Fixtures.names)
    func prefixGivesNoOtherType(name: String) throws {
        let data = try Fixtures.data(named: name)
        // For a file with an ID3 header, the prefix is not enough
        guard !data.starts(with: Data("ID3".utf8)) else {
            return
        }
        let type = FileType.detect(in: data)
        for count in Self.statedPrefixes {
            guard let found = FileType.detect(in: data.prefix(count)),
                case .prefix(let enough) = FileType.dataRequirement(for: found.type),
                enough <= count
            else {
                continue
            }
            #expect(found == type, "the first \(count) bytes")
        }
    }

    /// The different prefixes that the library states for its types.
    private static let statedPrefixes: Set<Int> = Set(
        FileTypeExtension.allCases.compactMap { type in
            if case .prefix(let count) = FileType.dataRequirement(for: type) { count } else { nil }
        }
    )

    @Test("detects Windows registry export variants")
    func detectsWindowsRegistryExportVariants() {
        let regedit4CRLF = Data("REGEDIT4\r\n\r\n[HKEY_CURRENT_USER\\Software\\Test]\r\n".utf8)
        let regedit4LF = Data("REGEDIT4\n\n[HKEY_CURRENT_USER\\Software\\Test]\n".utf8)
        let regedit5 =
            Data([0xFF, 0xFE])
            + ("Windows Registry Editor Version 5.00\r\n\r\n[HKEY_CURRENT_USER\\Software\\Test]\r\n"
                .data(using: .utf16LittleEndian) ?? Data())

        #expect(FileType.detect(in: regedit4CRLF)?.type == .reg)
        #expect(FileType.detect(in: regedit4LF)?.type == .reg)
        #expect(FileType.detect(in: regedit5)?.type == .reg)
    }

    @Test("detects within mime groups")
    func detectsWithinMIMEGroups() throws {
        let imageData = try Fixtures.data(named: "fixture.jpg")
        let audioData = try Fixtures.data(named: "fixture.mp3")
        let documentData = try Fixtures.data(named: "fixture.docx")

        #expect(FileType.detect(in: imageData, matching: .image)?.type == .jpg)
        #expect(FileType.detect(in: imageData, matching: .audio) == nil)
        #expect(FileType.detect(in: audioData, matching: .audio)?.type == .mp3)
        #expect(FileType.detect(in: documentData, matching: .application)?.type == .docx)
    }

    @Test(
        "a search in some groups gives the type of the file or none",
        arguments: Fixtures.names
    )
    func groupsDoNotChangeTheType(name: String) throws {
        let data = try Fixtures.data(named: name)
        let type = FileType.detect(in: data)
        let severalGroups: [[FileTypeMIMEGroup]] = [
            [.audio, .video], [.image, .audio, .video], FileTypeMIMEGroup.allCases, [],
        ]
        for groups in FileTypeMIMEGroup.allCases.map({ [$0] }) + severalGroups {
            let expected = type.flatMap { groups.contains($0.mimeGroup) ? $0 : nil }
            #expect(FileType.detect(in: data, matching: groups) == expected, "\(groups)")
        }
    }

    @Test(
        "a file with a brand of another group is no MP4 video",
        arguments: [
            ("heic", .image), ("avif", .image), ("crx ", .image), ("M4A ", .audio),
            ("M4B ", .audio), ("M4P ", .audio), ("F4A ", .audio), ("F4P ", .video),
            ("isom", .video), ("mif3avif", .image), ("mif3heic", .image), ("mif3", .image),
        ] as [(String, FileTypeMIMEGroup)]
    )
    func groupOfABrand(brand: String, group: FileTypeMIMEGroup) {
        let data = Data([0, 0, 0, 24]) + Data("ftyp\(brand)".utf8) + Data(count: 12)
        #expect(FileType.detect(in: data, matching: group)?.mimeGroup == group)
        #expect((FileType.detect(in: data, matching: .video) != nil) == (group == .video))
    }

    @Test(
        "an image has the type of an image, also if its main brand is not known",
        arguments: [
            ("heic", "mif1heic", "image/heic"), ("heix", "mif1heic", "image/heic"),
            ("heim", "mif1heic", "image/heic"), ("heis", "mif1heic", "image/heic"),
            ("hevc", "mif1heic", "image/heic-sequence"),
            ("hevx", "mif1heic", "image/heic-sequence"),
            ("hevm", "mif1heic", "image/heic-sequence"),
            ("hevs", "mif1heic", "image/heic-sequence"),
            ("mif1", "mif1heic", "image/heif"), ("msf1", "mif1heic", "image/heif-sequence"),
            ("miaf", "mif1avif", "image/avif"), ("miaf", "mif1miaf", "image/heif"),
            ("1234", "mif1heic", "image/heif"), ("1234", "isomhevs", "image/heif"),
            ("1234", "msf1avis", "image/avif"),
            // A video can also contain an image
            ("isom", "mif1heic", "video/mp4"), ("mp42", "mif1avif", "video/mp4"),
            ("dash", "mif1heic", "video/mp4"), ("M4V ", "mif1heic", "video/x-m4v"),
            ("qt  ", "mif1heic", "video/quicktime"), ("1234", "isommp42", "video/mp4"),
            ("1234", "", "video/mp4"),
        ]
    )
    func detectsImagesByCompatibleBrands(brand: String, compatible: String, mime: String) {
        let header = Data("ftyp\(brand)\0\0\0\0\(compatible)".utf8)
        // The bytes after the list look like a brand, but they are not a part of it
        let data = Data([0, 0, 0, UInt8(header.count + 4)]) + header + Data("avif".utf8)
        #expect(FileType.detect(in: data)?.mime == mime)
    }

    @Test(
        "a damaged list of brands does not stop the search",
        arguments: [0, 1, 17, .max] as [UInt32]
    )
    func detectsVideosWithADamagedListOfBrands(size: UInt32) {
        let data =
            withUnsafeBytes(of: size.bigEndian) { Data($0) } + Data("ftyp1234\0\0\0\0iso".utf8)
        #expect(FileType.detect(in: data)?.type == .mp4)
    }

    @Test("an old QuickTime file can start with unused space", arguments: ["free", "skip", "wide"])
    func detectsUnusedSpaceBeforeAMovie(name: String) {
        let space = Data([0, 0, 0, 16]) + Data(name.utf8) + Data(count: 8)
        let movie = Data([0, 0, 0, 8]) + Data("moov".utf8)
        #expect(FileType.detect(in: space + movie)?.type == .mov)
    }

    @Test(
        "an image with the short header has the format of its content after the brand",
        arguments: [
            ("avif", .avif, "image/avif"), ("heic", .heic, "image/heif"),
            ("\0\0\0\0", .heic, "image/heif"),
        ] as [(String, FileTypeExtension, String)]
    )
    func detectsShortImageHeaders(format: String, type: FileTypeExtension, mime: String) {
        let data =
            Data([0, 0, 0, 16]) + Data("ftypmif3\(format)".utf8) + Data([0, 0, 4, 0x17])
            + Data("mini".utf8)
        #expect(FileType.detect(in: data)?.type == type)
        #expect(FileType.detect(in: data)?.mime == mime)
        #expect(FileType.detect(in: data, matching: .video) == nil)
    }

    @Test("states a prefix for a group only if it is enough", arguments: Fixtures.names)
    func statesASufficientPrefixForAGroup(name: String) throws {
        let data = try Fixtures.data(named: name)
        // For a file with an ID3 header, the prefix is not enough
        guard let type = FileType.detect(in: data), !data.starts(with: Data("ID3".utf8)),
            case .prefix(let count) = FileType.dataRequirement(for: type.mimeGroup)
        else {
            return
        }
        #expect(FileType.detect(in: data.prefix(count), matching: type.mimeGroup) == type)
    }

    @Test("detects streaming manifests without falling back to generic xml")
    func detectsStreamingManifests() {
        let dashManifest = Data(
            """
            <?xml version="1.0" encoding="UTF-8"?>
            <MPD xmlns="urn:mpeg:dash:schema:mpd:2011" type="static"></MPD>
            """.utf8
        )
        let smoothManifest = Data(
            """
            <?xml version="1.0" encoding="utf-8"?>
            <SmoothStreamingMedia MajorVersion="2" MinorVersion="1"></SmoothStreamingMedia>
            """.utf8
        )
        let hlsManifest = Data(
            """
            #EXTM3U
            #EXT-X-VERSION:3
            #EXT-X-TARGETDURATION:6
            #EXTINF:6.000,
            segment0.ts
            #EXT-X-ENDLIST
            """.utf8
        )

        #expect(FileType.detect(in: dashManifest)?.type == .mpd)
        #expect(FileType.detect(in: smoothManifest)?.type == .ism)
        #expect(FileType.detect(in: hlsManifest)?.type == .m3u)
    }

    @Test("does not treat generic xml or m3u as streaming manifests")
    func avoidsStreamingManifestFalsePositives() {
        let genericXML = Data(
            """
            <?xml version="1.0" encoding="UTF-8"?>
            <root>Hello</root>
            """.utf8
        )
        let genericM3U = Data(
            """
            #EXTM3U
            #EXTINF:123,Example Artist - Example Song
            example.mp3
            """.utf8
        )

        #expect(FileType.detect(in: genericXML)?.type == .xml)
        #expect(FileType.detect(in: genericM3U) == nil)
    }

    @Test("returns nil for truncated matroska header")
    func returnsNilForTruncatedMatroskaHeader() {
        let data = Data([0x1A, 0x45, 0xDF, 0xA3])
        #expect(FileType.detect(in: data) == nil)
    }

    @Test("returns nil for truncated asar header")
    func returnsNilForTruncatedAsarHeader() {
        let data = Data([0x04, 0x00, 0x00, 0x00])
        #expect(FileType.detect(in: data) == nil)
    }

    @Test("a file with only the signature of PNG is a PNG")
    func detectsAPNGWithoutChunks() {
        let data = Data([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A])
        #expect(FileType.detect(in: data)?.type == .png)
        #expect(FileType.detect(in: data.dropLast()) == nil)
    }

    @Test("returns nil for unknown data")
    func returnsNilForUnknownData() {
        let data = Data([0xDE, 0xAD, 0xBE, 0xEF, 0x00, 0x01, 0x02, 0x03])
        #expect(FileType.detect(in: data) == nil)
    }

    #if canImport(UniformTypeIdentifiers)
        @Test("detects file types from UTI identifiers")
        func detectsFromUTI() {
            #expect(FileType.detect(uti: "public.jpeg")?.type == .jpg)
            #expect(FileType.detect(uti: "com.adobe.pdf")?.type == .pdf)
            #expect(FileType.detect(uti: "public.png")?.type == .png)
            #expect(FileType.detect(uti: "public.mp3")?.type == .mp3)
            #expect(
                FileType.detect(uti: "org.openxmlformats.wordprocessingml.document")?.type == .docx
            )
            #expect(FileType.detect(uti: "public.mpeg-4")?.type == .mp4)
            #expect(FileType.detect(uti: "com.compuserve.gif")?.type == .gif)
            #expect(FileType.detect(uti: "public.zip-archive")?.type == .zip)
            #expect(FileType.detect(uti: "org.webmproject.webp")?.type == .webp)
        }

        @Test("detects file types from UTType values")
        func detectsFromUTType() {
            #expect(FileType.detect(utType: .jpeg)?.type == .jpg)
            #expect(FileType.detect(utType: .pdf)?.type == .pdf)
            #expect(FileType.detect(utType: .png)?.type == .png)
            #expect(FileType.detect(utType: .gif)?.type == .gif)
            #expect(FileType.detect(utType: .svg)?.type == .svg)
            #expect(FileType.detect(utType: .mp3)?.type == .mp3)
            #expect(FileType.detect(utType: .mpeg4Movie)?.type == .mp4)
            #expect(FileType.detect(uti: "com.microsoft.windows-media-wma")?.type == .wma)
            #expect(FileType.detect(uti: "com.microsoft.windows-media-wmv")?.type == .wmv)
            #expect(FileType.detect(uti: "com.microsoft.advanced-systems-format")?.type == .asf)
        }

        @Test(
            "finds the type of system types with several names",
            arguments: [
                (.mpeg4Audio, .m4a), (.mpeg2TransportStream, .mts),
                (.appleProtectedMPEG4Audio, .m4p),
            ] as [(UTType, FileTypeExtension)]
        )
        func detectsSystemTypes(utType: UTType, type: FileTypeExtension) {
            #expect(FileType.detect(utType: utType)?.type == type)
        }

        @Test(
            "finds the type by each name of a system type",
            arguments: [
                (["application/lzh", "application/x-lzh-compressed"], ["lha", "lzh"], .lzh),
                (["application/vnd.sqlite3", "application/x-sqlite3"], ["db", "sqlite"], .sql),
                (["audio/mp4"], ["m4b"], .m4b),
                (["application/x-unknown"], ["unknown", "png"], .png),
                (["application/x-unknown"], ["unknown"], nil),
                ([], [], nil),
            ] as [([String], [String], FileTypeExtension?)]
        )
        func detectsByAllNames(mimeTypes: [String], extensions: [String], type: FileTypeExtension?)
        {
            #expect(FileType.type(withMIMETypes: mimeTypes, extensions: extensions)?.type == type)
        }

        @Test(
            "finds the type of system types that only some apps define",
            arguments: [("public.archive.lha", .lzh), ("org.sqlite.sqlite3", .sql)]
                as [(String, FileTypeExtension)]
        )
        func detectsTypesOfApps(identifier: String, type: FileTypeExtension) {
            #expect(UTType(identifier) == nil || FileType.detect(uti: identifier)?.type == type)
        }

        @Test("returns nil for unknown UTI")
        func returnsNilForUnknownUTI() {
            #expect(FileType.detect(uti: "com.example.nonexistent-format-12345") == nil)
        }
    #endif

    @Test("an MPEG audio header has a version, a layer and rates that exist")
    func detectsMPEGAudioHeaders() {
        for second in UInt8(0xE0)...0xFF {
            for third in UInt8.min...UInt8.max {
                let (version, layer) = (second >> 3 & 0b11, second >> 1 & 0b11)
                let (bitRate, sampleRate) = (third >> 4, third >> 2 & 0b11)
                // 0xFF 0xFE is also the start of a text in UTF-16
                let isAudio =
                    version != 0b01 && bitRate != 0b1111 && sampleRate != 0b11 && second != 0xFE
                let expected: FileTypeExtension? =
                    switch layer {
                        case 0b00: second & 0x10 != 0 ? .aac : nil
                        case 0b01: isAudio ? .mp3 : nil
                        case 0b10: isAudio ? .mp2 : nil
                        default: isAudio ? .mp1 : nil
                    }
                let data = Data([0xFF, second, third]) + Data(count: 15)
                #expect(FileType.detect(in: data)?.type == expected, "\(second) \(third)")
            }
        }
    }

    @Test("a text in UTF-16 is not audio")
    func returnsNilForUTF16Text() throws {
        let text = try #require("A text for a person, not music".data(using: .utf16LittleEndian))
        #expect(FileType.detect(in: Data([0xFF, 0xFE]) + text) == nil)
    }

    @Test(
        "the number after the first four bytes separates programs from Java classes",
        arguments: [(1, .macho), (30, .macho), (31, nil), (44, nil), (45, .class), (70, .class)]
            as [(UInt8, FileTypeExtension?)]
    )
    func detectsJavaClasses(number: UInt8, expected: FileTypeExtension?) {
        let data = Data([0xCA, 0xFE, 0xBA, 0xBE, 0x00, 0x00, 0x00, number])
        #expect(FileType.detect(in: data)?.type == expected)
    }

    @Test(
        "a file that only starts like a type does not have it",
        arguments: [
            ("caff\0\u{1}\0\0desc", .caf),
            ("caff\0\u{2}\0\0desc", nil),
            ("caff\0\u{1}\0\0data", nil),
            ("FRM8\0\0\0\0\0\0\0\0DSD ", .dff),
            ("FRM8\0\0\0\0\0\0\0\0DST ", nil),
            ("RIFF\0\0\0\0WAVE", .wav),
            ("RF64\0\0\0\0WAVE", .wav),
            ("BW64\0\0\0\0WAVE", .wav),
            ("RF64\0\0\0\0AVI ", nil),
            ("RF64 is a WAVE file", nil),
            ("FORM\0\0\0\0AIFF", .aif),
            ("FORM\0\0\0\0AIFC", .aif),
            ("FORM\0\0\0\0AIFX", nil),
            ("070701", .cpio),
            ("070702", .cpio),
            ("070703", nil),
            ("IIRO\u{8}\0\0\0\u{17}\0", .orf),
            ("IIRS\u{8}\0\0\0\u{12}\0", .orf),
            ("MMOR\0\0\0\u{8}\0\u{14}", .orf),
            ("MMOR\u{8}\0\0\0\u{14}\0", nil),
            ("MMORPG is a kind of game", nil),
        ] as [(String, FileTypeExtension?)]
    )
    func detectsOnlyCompleteSignatures(start: String, expected: FileTypeExtension?) {
        #expect(FileType.detect(in: Data(start.utf8))?.type == expected)
    }

    @Test(
        "a less common variant of a format has the same type",
        arguments: [
            // A font for Apple systems
            (Array("true".utf8) + [0x00, 0x09, 0x00, 0x80], .ttf),
            (Array("wOFFtrue".utf8), .woff), (Array("wOF2true".utf8), .woff2),
            (Array("true, but not a font".utf8), nil),
            // A Flash file with LZMA compression
            (Array("ZWS".utf8) + [13, 0, 2, 0, 0, 0, 1, 0, 0, 0x5D, 0, 0, 0x20, 0], .swf),
            (Array("ZWS is short for zero-width space".utf8), nil),
            // Recorded packets with times in nanoseconds
            ([0x4D, 0x3C, 0xB2, 0xA1, 2, 0, 4, 0], .pcap),
            ([0xA1, 0xB2, 0x3C, 0x4D, 0, 2, 0, 4], .pcap),
            // BigTIFF
            ([0x49, 0x49, 0x2B, 0, 8, 0, 0, 0, 16, 0, 0, 0, 0, 0, 0, 0], .tif),
            ([0x4D, 0x4D, 0, 0x2B, 0, 8, 0, 0, 0, 0, 0, 0, 0, 0, 0, 16], .tif),
            ([0x49, 0x49, 0x2B, 0, 4, 0, 0, 0], nil), ([0x49, 0x49, 0x2B, 0], nil),
        ] as [([UInt8], FileTypeExtension?)]
    )
    func detectsVariants(start: [UInt8], expected: FileTypeExtension?) {
        #expect(FileType.detect(in: Data(start))?.type == expected)
    }

    @Test("only the bytes at 32 KB identify the image of a disc")
    func detectsDiscImages() {
        let image = Data(count: 32_769) + Data("CD001".utf8)
        #expect(FileType.detect(in: image)?.type == .iso)
        #expect(FileType.detect(in: image.dropLast()) == nil)
        #expect(FileType.detect(in: Data([0]) + image) == nil)
        #expect(FileType.dataRequirement(for: .iso) == .prefix(image.count))
        // The other types do not need these bytes. An SVG image needs the most in its group.
        #expect(FileType.minimumPrefixBytes(for: .image) == 16_384)
        #expect(FileType.minimumPrefixBytes(for: .png) < 4_096)
        #expect(FileTypeDefinition.longestSignatureLength < 4_096)
    }

    @Test("returns nil for malformed named fixtures")
    func returnsNilForMalformedNamedFixtures() throws {
        #expect(try FileType.read(from: Fixtures.url(named: "fixture-json.webp")).get() == nil)
        #expect(try FileType.read(from: Fixtures.url(named: "fixture.unicorn")).get() == nil)
        // These start like an AIFF file
        #expect(try FileType.read(from: Fixtures.url(named: "fixture-iff-ilbm.aif")).get() == nil)
        #expect(try FileType.read(from: Fixtures.url(named: "fixture-iff-8svx.aif")).get() == nil)
        #expect(try FileType.read(from: Fixtures.url(named: "fixture-form-text.aif")).get() == nil)
    }
}
