import Bytes
import Foundation

/// The formats that a ZIP archive can have, if it is more than an archive.
let zipContentFormats: [Format] = [
    .xpi, .jar, .apk, .docx, .docm, .dotx, .dotm, .pptx, .pptm, .ppsx, .ppsm, .potx, .potm,
    .xlsx, .xlsm, .xltx, .xltm, .vsdx, .epub, .odt, .ott, .ods, .ots, .odp, .otp, .odg, .otg,
    .threemf,
]

/// Finds the format of the content of a ZIP archive.
///
/// This has three steps: read the entries, collect the evidence, and decide.
func zipFormat(_ archive: ByteSection) -> Result<Format?, ByteReaderError> {
    zipEntries(in: archive)
        .flatMap { entries in ZipEvidence.collect(from: entries, in: archive) }
        .map(\.format)
}

/// What the entries of a ZIP archive say about its content.
struct ZipEvidence: Equatable {
    /// The MIME type in the entry `mimetype`. OpenDocument files and EPUB books have it.
    var mimeType: String?
    /// The MIME type of the main part of a Microsoft Office file or a 3MF model.
    var mainPartType: String?
    /// Whether the signature of a Firefox add-on is there.
    var hasMozillaSignature = false
    /// Whether the code or the manifest of an Android app is there.
    var hasAndroidProgram = false
    /// Whether the manifest of a Java archive is there.
    var hasJavaManifest = false
    /// Whether a 3MF model is there.
    var hasModel = false
}

extension ZipEvidence {
    /// Collects the evidence from the names of the entries, and from the text of two of them.
    ///
    /// Only the first entry with a name counts. So an archive with a thousand entries of the same
    /// name does not cost more than a correct one.
    static func collect(
        from entries: [ZipEntry], in archive: ByteSection
    ) -> Result<ZipEvidence, ByteReaderError> {
        text(of: "mimetype", entries, archive).flatMap { mimeType in
            text(of: "[Content_Types].xml", entries, archive).map { contentTypes in
                ZipEvidence(
                    mimeType: mimeType,
                    mainPartType: contentTypes.flatMap(mainPartType(inContentTypes:)),
                    hasMozillaSignature: entries.contains { $0.name == "META-INF/mozilla.rsa" },
                    hasAndroidProgram: entries.contains { isAndroidProgram($0.name) },
                    hasJavaManifest: entries.contains { $0.name == "META-INF/MANIFEST.MF" },
                    hasModel: entries.contains {
                        $0.name.hasPrefix("3D/") && $0.name.hasSuffix(".model")
                    })
            }
        }
    }

    private static func text(
        of name: String, _ entries: [ZipEntry], _ archive: ByteSection
    ) -> Result<String?, ByteReaderError> {
        entries.first { $0.name == name }?.text(in: archive) ?? .success(nil)
    }

    /// The format that the evidence shows, or `nil` if the file is only an archive.
    var format: Format? {
        if hasMozillaSignature {
            return .xpi
        }
        return mimeType.flatMap(Format.init(packageType:))
            ?? mainPartType.flatMap(Format.init(packageType:))
            // An Android app also has the manifest of a Java archive
            ?? (hasAndroidProgram ? .apk : hasJavaManifest ? .jar : hasModel ? .threemf : nil)
    }
}

/// Returns `true` for the manifest of an Android app, and for its code: `classes.dex`,
/// `classes2.dex` and so on.
private func isAndroidProgram(_ name: String) -> Bool {
    name == "AndroidManifest.xml"
        || name.hasPrefix("classes") && name.hasSuffix(".dex")
            && name.dropFirst(7).dropLast(4).allSatisfy(\.isNumber)
}

private let modelType = "application/vnd.ms-package.3dmanufacturing-3dmodel+xml"

/// Returns the type of the main part from the list of types in an Office file or a 3MF model.
///
/// The type of the main part of an Office file ends with `.main+xml`. The part before that is the
/// MIME type of the whole file.
private func mainPartType(inContentTypes xml: String) -> String? {
    let xml = xml.lowercased()
    if let end = xml.range(of: ".main+xml\"")?.lowerBound {
        let start = xml[..<end].lastIndex(of: "\"").map(xml.index(after:)) ?? xml.startIndex
        return String(xml[start..<end])
    }
    return xml.contains("contenttype=\"\(modelType)\"") ? modelType : nil
}

extension Format {
    /// Finds the format of a package from the MIME type that it gives itself.
    init?(packageType: String) {
        switch packageType.lowercased() {
            case "application/epub+zip": self = .epub
            case "application/vnd.oasis.opendocument.text": self = .odt
            case "application/vnd.oasis.opendocument.text-template": self = .ott
            case "application/vnd.oasis.opendocument.spreadsheet": self = .ods
            case "application/vnd.oasis.opendocument.spreadsheet-template": self = .ots
            case "application/vnd.oasis.opendocument.presentation": self = .odp
            case "application/vnd.oasis.opendocument.presentation-template": self = .otp
            case "application/vnd.oasis.opendocument.graphics": self = .odg
            case "application/vnd.oasis.opendocument.graphics-template": self = .otg
            case "application/vnd.openxmlformats-officedocument.wordprocessingml.document":
                self = .docx
            case "application/vnd.openxmlformats-officedocument.wordprocessingml.template":
                self = .dotx
            case "application/vnd.ms-word.document.macroenabled",
                "application/vnd.ms-word.document.macroenabled.12":
                self = .docm
            case "application/vnd.ms-word.template.macroenabledtemplate",
                "application/vnd.ms-word.template.macroenabled.12":
                self = .dotm
            case "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet": self = .xlsx
            case "application/vnd.openxmlformats-officedocument.spreadsheetml.template":
                self = .xltx
            case "application/vnd.ms-excel.sheet.macroenabled",
                "application/vnd.ms-excel.sheet.macroenabled.12":
                self = .xlsm
            case "application/vnd.ms-excel.template.macroenabled",
                "application/vnd.ms-excel.template.macroenabled.12":
                self = .xltm
            case "application/vnd.openxmlformats-officedocument.presentationml.presentation":
                self = .pptx
            case "application/vnd.openxmlformats-officedocument.presentationml.slideshow":
                self = .ppsx
            case "application/vnd.openxmlformats-officedocument.presentationml.template":
                self = .potx
            case "application/vnd.ms-powerpoint.presentation.macroenabled",
                "application/vnd.ms-powerpoint.presentation.macroenabled.12":
                self = .pptm
            case "application/vnd.ms-powerpoint.slideshow.macroenabled",
                "application/vnd.ms-powerpoint.slideshow.macroenabled.12":
                self = .ppsm
            case "application/vnd.ms-powerpoint.template.macroenabled",
                "application/vnd.ms-powerpoint.template.macroenabled.12":
                self = .potm
            case "application/vnd.ms-visio.drawing", "application/vnd.visio": self = .vsdx
            case modelType: self = .threemf
            default: return nil
        }
    }
}
