/// The complete definition of a document that is a ZIP archive and has its own MIME type inside.
struct ZipDocument: Sendable {
    let type: FileType
    /// The MIME types that such documents have inside, in lowercase.
    let mimeTypes: [String]
}

extension ZipDocument {
    /// The documents that a ZIP archive can be.
    @ListBuilder<ZipDocument> static var all: [ZipDocument] {
        // EPUB books and OpenDocument files have the entry `mimetype`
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

        // Microsoft Office files have the type of their main part in a list. Programs also use
        // other names than the registered ones for some of these types.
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

        // A 3MF model has only the type of its main part
        ZipDocument(
            type: FileType(type: .threemf, ext: "3mf", mime: "model/3mf"),
            mimeTypes: [modelType]
        )
    }

    /// The type of the main part of a 3MF model.
    static let modelType = "application/vnd.ms-package.3dmanufacturing-3dmodel+xml"

    /// Finds the document with a MIME type inside. Uppercase and lowercase letters are the same.
    static func type(withMIMEType mimeType: String) -> FileTypeExtension? {
        typesByMIMEType[mimeType.lowercased()]
    }

    private static let typesByMIMEType = Dictionary(
        uniqueKeysWithValues: all.flatMap { document in
            document.mimeTypes.map { ($0, document.type.type) }
        }
    )

    private init(_ type: FileTypeExtension, ext: String, mime: String, also others: [String] = []) {
        self.init(type: FileType(type: type, ext: ext, mime: mime), mimeTypes: [mime] + others)
    }
}
