/// A description of a document format that is a ZIP archive and contains its own MIME type.
///
/// To add such a format, add a case to ``FileTypeExtension`` and a value to ``all``.
struct ZipDocument: Sendable {
    /// The file type of the document.
    let fileType: FileType
    /// The MIME types that these documents contain, in lowercase.
    let mimeTypes: [String]
}

extension ZipDocument {
    /// All document formats that contain their own MIME type.
    @ArrayBuilder<ZipDocument> static var all: [ZipDocument] {
        // EPUB books and OpenDocument files have their MIME type in the entry `mimetype`
        ZipDocument(.epub, ext: "epub", mime: "application/epub+zip")
        ZipDocument(.odt, ext: "odt", mime: "application/vnd.oasis.opendocument.text")
        ZipDocument(.ott, ext: "ott", mime: "application/vnd.oasis.opendocument.text-template")
        ZipDocument(.ods, ext: "ods", mime: "application/vnd.oasis.opendocument.spreadsheet")
        ZipDocument(
            .ots,
            ext: "ots",
            mime: "application/vnd.oasis.opendocument.spreadsheet-template"
        )
        ZipDocument(.odp, ext: "odp", mime: "application/vnd.oasis.opendocument.presentation")
        ZipDocument(
            .otp,
            ext: "otp",
            mime: "application/vnd.oasis.opendocument.presentation-template"
        )
        ZipDocument(.odg, ext: "odg", mime: "application/vnd.oasis.opendocument.graphics")
        ZipDocument(.otg, ext: "otg", mime: "application/vnd.oasis.opendocument.graphics-template")

        // Microsoft Office files list the type of each part in the entry `[Content_Types].xml`. For
        // some formats, programs also use MIME types that are not registered.
        ZipDocument(
            .docx,
            ext: "docx",
            mime: "application/vnd.openxmlformats-officedocument.wordprocessingml.document"
        )
        ZipDocument(
            .docm,
            ext: "docm",
            mime: "application/vnd.ms-word.document.macroenabled.12",
            also: ["application/vnd.ms-word.document.macroenabled"]
        )
        ZipDocument(
            .dotx,
            ext: "dotx",
            mime: "application/vnd.openxmlformats-officedocument.wordprocessingml.template"
        )
        ZipDocument(
            .dotm,
            ext: "dotm",
            mime: "application/vnd.ms-word.template.macroenabled.12",
            also: ["application/vnd.ms-word.template.macroenabledtemplate"]
        )
        ZipDocument(
            .xlsx,
            ext: "xlsx",
            mime: "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet"
        )
        ZipDocument(
            .xlsm,
            ext: "xlsm",
            mime: "application/vnd.ms-excel.sheet.macroenabled.12",
            also: ["application/vnd.ms-excel.sheet.macroenabled"]
        )
        ZipDocument(
            .xltx,
            ext: "xltx",
            mime: "application/vnd.openxmlformats-officedocument.spreadsheetml.template"
        )
        ZipDocument(
            .xltm,
            ext: "xltm",
            mime: "application/vnd.ms-excel.template.macroenabled.12",
            also: ["application/vnd.ms-excel.template.macroenabled"]
        )
        ZipDocument(
            .pptx,
            ext: "pptx",
            mime: "application/vnd.openxmlformats-officedocument.presentationml.presentation"
        )
        ZipDocument(
            .pptm,
            ext: "pptm",
            mime: "application/vnd.ms-powerpoint.presentation.macroenabled.12",
            also: ["application/vnd.ms-powerpoint.presentation.macroenabled"]
        )
        ZipDocument(
            .ppsx,
            ext: "ppsx",
            mime: "application/vnd.openxmlformats-officedocument.presentationml.slideshow"
        )
        ZipDocument(
            .ppsm,
            ext: "ppsm",
            mime: "application/vnd.ms-powerpoint.slideshow.macroenabled.12",
            also: ["application/vnd.ms-powerpoint.slideshow.macroenabled"]
        )
        ZipDocument(
            .potx,
            ext: "potx",
            mime: "application/vnd.openxmlformats-officedocument.presentationml.template"
        )
        ZipDocument(
            .potm,
            ext: "potm",
            mime: "application/vnd.ms-powerpoint.template.macroenabled.12",
            also: ["application/vnd.ms-powerpoint.template.macroenabled"]
        )
        ZipDocument(
            .vsdx,
            ext: "vsdx",
            mime: "application/vnd.visio",
            also: ["application/vnd.ms-visio.drawing"]
        )

        // A 3MF model contains the type of its main part, but not its own MIME type
        ZipDocument(
            fileType: FileType(type: .threemf, ext: "3mf", mime: "model/3mf"),
            mimeTypes: [modelMIMEType]
        )
    }

    /// The MIME type of the main part of a 3MF model.
    static let modelMIMEType = "application/vnd.ms-package.3dmanufacturing-3dmodel+xml"

    /// Returns the type of the document that contains a MIME type, or `nil` if there is none.
    ///
    /// - Parameter mimeType: The MIME type, in uppercase or lowercase letters.
    static func type(withMIMEType mimeType: String) -> FileTypeExtension? {
        typesByMIMEType[mimeType.lowercased()]
    }

    private static let typesByMIMEType = Dictionary(
        uniqueKeysWithValues: all.flatMap { document in
            document.mimeTypes.map { ($0, document.fileType.type) }
        }
    )

    /// Creates a description of a document format.
    ///
    /// - Parameters:
    ///   - type: The type of the document.
    ///   - ext: The usual file extension, without a dot.
    ///   - mime: The MIME type, which the document also contains.
    ///   - others: Other MIME types that some programs write, in lowercase.
    private init(_ type: FileTypeExtension, ext: String, mime: String, also others: [String] = []) {
        self.init(fileType: FileType(type: type, ext: ext, mime: mime), mimeTypes: [mime] + others)
    }
}
