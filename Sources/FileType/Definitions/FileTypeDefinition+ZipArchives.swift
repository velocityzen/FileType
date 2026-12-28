extension FileTypeDefinition {
    /// ZIP archives, and the documents, packages and apps that are ZIP archives.
    @ArrayBuilder<FileTypeDefinition> static var zipArchives: [FileTypeDefinition] {
        FileTypeDefinition(Zip.self) {
            Kind(.mozillaSignature) {
                FileType(type: .xpi, ext: "xpi", mime: "application/x-xpinstall")
            }
            zipDocuments
            // An Android app also has the manifest of a Java archive, so it comes first
            Kind(.androidProgram) {
                FileType(type: .apk, ext: "apk", mime: "application/vnd.android.package-archive")
            }
            Kind(.javaManifest) {
                FileType(type: .jar, ext: "jar", mime: "application/java-archive")
            }
            Kind(.model) { model }
            Kind(.keynote) {
                FileType(type: .key, ext: "key", mime: "application/vnd.apple.keynote")
            }
            Kind(.numbers) {
                FileType(type: .numbers, ext: "numbers", mime: "application/vnd.apple.numbers")
            }
            Kind(.pages) {
                FileType(type: .pages, ext: "pages", mime: "application/vnd.apple.pages")
            }
        }
        FileTypeDefinition(.zip, ext: "zip", mime: "application/zip") { Zip.signature }
    }

    /// The documents that contain a MIME type.
    @ArrayBuilder<Kind<Zip>> static var zipDocuments: [Kind<Zip>] {
        // EPUB books and OpenDocument files have their MIME type in the entry `mimetype`
        Kind(document: .epub, ext: "epub", mime: "application/epub+zip")
        Kind(document: .odt, ext: "odt", mime: "application/vnd.oasis.opendocument.text")
        Kind(document: .ott, ext: "ott", mime: "application/vnd.oasis.opendocument.text-template")
        Kind(document: .ods, ext: "ods", mime: "application/vnd.oasis.opendocument.spreadsheet")
        Kind(
            document: .ots,
            ext: "ots",
            mime: "application/vnd.oasis.opendocument.spreadsheet-template"
        )
        Kind(document: .odp, ext: "odp", mime: "application/vnd.oasis.opendocument.presentation")
        Kind(
            document: .otp,
            ext: "otp",
            mime: "application/vnd.oasis.opendocument.presentation-template"
        )
        Kind(document: .odg, ext: "odg", mime: "application/vnd.oasis.opendocument.graphics")
        Kind(
            document: .otg,
            ext: "otg",
            mime: "application/vnd.oasis.opendocument.graphics-template"
        )

        // Microsoft Office files list the type of each part in the entry `[Content_Types].xml`. For
        // some formats, programs also use MIME types that are not registered.
        Kind(
            document: .docx,
            ext: "docx",
            mime: "application/vnd.openxmlformats-officedocument.wordprocessingml.document"
        )
        Kind(
            document: .docm,
            ext: "docm",
            mime: "application/vnd.ms-word.document.macroenabled.12",
            also: "application/vnd.ms-word.document.macroenabled"
        )
        Kind(
            document: .dotx,
            ext: "dotx",
            mime: "application/vnd.openxmlformats-officedocument.wordprocessingml.template"
        )
        Kind(
            document: .dotm,
            ext: "dotm",
            mime: "application/vnd.ms-word.template.macroenabled.12",
            also: "application/vnd.ms-word.template.macroenabledtemplate"
        )
        Kind(
            document: .xlsx,
            ext: "xlsx",
            mime: "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet"
        )
        Kind(
            document: .xlsm,
            ext: "xlsm",
            mime: "application/vnd.ms-excel.sheet.macroenabled.12",
            also: "application/vnd.ms-excel.sheet.macroenabled"
        )
        Kind(
            document: .xltx,
            ext: "xltx",
            mime: "application/vnd.openxmlformats-officedocument.spreadsheetml.template"
        )
        Kind(
            document: .xltm,
            ext: "xltm",
            mime: "application/vnd.ms-excel.template.macroenabled.12",
            also: "application/vnd.ms-excel.template.macroenabled"
        )
        Kind(
            document: .pptx,
            ext: "pptx",
            mime: "application/vnd.openxmlformats-officedocument.presentationml.presentation"
        )
        Kind(
            document: .pptm,
            ext: "pptm",
            mime: "application/vnd.ms-powerpoint.presentation.macroenabled.12",
            also: "application/vnd.ms-powerpoint.presentation.macroenabled"
        )
        Kind(
            document: .ppsx,
            ext: "ppsx",
            mime: "application/vnd.openxmlformats-officedocument.presentationml.slideshow"
        )
        Kind(
            document: .ppsm,
            ext: "ppsm",
            mime: "application/vnd.ms-powerpoint.slideshow.macroenabled.12",
            also: "application/vnd.ms-powerpoint.slideshow.macroenabled"
        )
        Kind(
            document: .potx,
            ext: "potx",
            mime: "application/vnd.openxmlformats-officedocument.presentationml.template"
        )
        Kind(
            document: .potm,
            ext: "potm",
            mime: "application/vnd.ms-powerpoint.template.macroenabled.12",
            also: "application/vnd.ms-powerpoint.template.macroenabled"
        )
        // A drawing, a template or a stencil. The forms with macros have no type here, because the
        // type vsdx says nothing about the macros.
        Kind(
            document: .vsdx,
            ext: "vsdx",
            mime: "application/vnd.visio",
            also: "application/vnd.ms-visio.drawing",
            "application/vnd.ms-visio.template",
            "application/vnd.ms-visio.stencil"
        )

        // A 3MF model contains the type of its main part, but not its own MIME type
        Kind(.mimeType(Zip.modelMIMEType)) { model }
    }

    private static let model = FileType(type: .threemf, ext: "3mf", mime: "model/3mf")
}
