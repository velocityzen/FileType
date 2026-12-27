import Bytes
import Foundation

/// Finds the format of the content of a ZIP archive.
///
/// This has three steps: read the entries, collect the evidence, and decide.
func zipFormat(_ archive: ByteSection) -> Result<FileTypeExtension?, ByteReaderError> {
    zipEntries(in: archive)
        .flatMap { entries in ZipEvidence.collect(from: entries, in: archive) }
        .map(\.type)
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
    /// The type of a document of Apple iWork.
    var iWorkType: FileTypeExtension?
}

extension ZipEvidence {
    /// Collects the evidence from the names of the entries, and from the content of a few of them.
    ///
    /// Only the first entry with a name counts. So an archive with a thousand entries of the same
    /// name does not cost more than a correct one.
    static func collect(
        from entries: [ZipEntry],
        in archive: ByteSection
    ) -> Result<ZipEvidence, ByteReaderError> {
        text(of: "mimetype", entries, archive).flatMap { mimeType in
            text(of: "[Content_Types].xml", entries, archive).flatMap { contentTypes in
                iWorkFormat(entries, in: archive).map { iWorkType in
                    ZipEvidence(
                        mimeType: mimeType,
                        mainPartType: contentTypes.flatMap(mainPartType(inContentTypes:)),
                        hasMozillaSignature: entries.contains { $0.name == "META-INF/mozilla.rsa" },
                        hasAndroidProgram: entries.contains { isAndroidProgram($0.name) },
                        hasJavaManifest: entries.contains { $0.name == "META-INF/MANIFEST.MF" },
                        hasModel: entries.contains {
                            $0.name.hasPrefix("3D/") && $0.name.hasSuffix(".model")
                        },
                        iWorkType: iWorkType
                    )
                }
            }
        }
    }

    private static func text(
        of name: String,
        _ entries: [ZipEntry],
        _ archive: ByteSection
    ) -> Result<String?, ByteReaderError> {
        entries.first { $0.name == name }?.text(in: archive) ?? .success(nil)
    }

    /// The type that the evidence shows, or `nil` if the file is only an archive.
    var type: FileTypeExtension? {
        if hasMozillaSignature {
            return .xpi
        }
        return mimeType.flatMap(ZipDocument.type(withMIMEType:))
            ?? mainPartType.flatMap(ZipDocument.type(withMIMEType:))
            // An Android app also has the manifest of a Java archive
            ?? (hasAndroidProgram ? .apk : hasJavaManifest ? .jar : hasModel ? .threemf : iWorkType)
    }
}

/// Returns `true` for the manifest of an Android app, and for its code: `classes.dex`,
/// `classes2.dex` and so on.
private func isAndroidProgram(_ name: String) -> Bool {
    name == "AndroidManifest.xml"
        || name.hasPrefix("classes") && name.hasSuffix(".dex")
            && name.dropFirst(7).dropLast(4).allSatisfy(\.isNumber)
}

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
    let modelType = ZipDocument.modelType
    return xml.contains("contenttype=\"\(modelType)\"") ? modelType : nil
}
