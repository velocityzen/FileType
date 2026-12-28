import Testing

@testable import FileType

@Suite("File extensions")
struct FileExtensionTests {
    @Test(
        "a type finds itself through each of its extensions",
        arguments: FileTypeExtension.allCases
    )
    func everyExtensionFindsItsType(type: FileTypeExtension) {
        let extensions = type.fileExtensions
        #expect(extensions.first == type.canonicalFileExtension)
        #expect(Set(extensions).count == extensions.count)
        for name in extensions {
            for form in [name, name.uppercased(), name.lowercased(), ".\(name)"] {
                let found = FileType.all(forFileExtension: form)
                #expect(Set(found).isSuperset(of: FileType.all(for: type)), "\(form)")
                #expect(Set(found).count == found.count, "\(form)")
            }
        }
    }

    @Test(
        "the extensions of media files give types of the correct group",
        arguments: [
            (.image, "jpg jpeg jpe png webp heic heif hif avif tif tiff"),
            (.image, "dng cr2 cr3 nef arw pef orf rw2 raf"),
            (.audio, "mp3 flac ogg oga opus wav aif aiff aifc m4a m4b ape wv wma"),
            (.video, "mp4 m4v mov mkv webm avi wmv"),
        ] as [(FileTypeMIMEGroup, String)]
    )
    func groups(group: FileTypeMIMEGroup, extensions: String) {
        for name in extensions.split(separator: " ") {
            let types = FileType.all(forFileExtension: String(name))
            #expect(!types.isEmpty, "\(name)")
            #expect(types.allSatisfy { $0.mimeGroup == group }, "\(name)")
        }
    }

    @Test(
        "one extension can have several types, and the canonical ones come first",
        arguments: [
            ("jpeg", [.jpg]), ("ogg", [.ogg, .oga, .opus, .spx]), ("oga", [.oga, .ogg]),
            ("png", [.png, .apng]), ("m4v", [.m4v, .mp4]), ("asf", [.asf, .wma, .wmv]),
            ("7z", [.sevenz]), ("Z", [.Z]), ("z", [.Z]), ("o", [.elf, .macho]),
            ("doc", [.cfb]), ("heif", [.heic, .heic, .heic, .heic]),
        ] as [(String, [FileTypeExtension])]
    )
    func severalTypes(name: String, types: [FileTypeExtension]) {
        #expect(FileType.all(forFileExtension: name).map(\.type) == types)
    }

    @Test("other names have no type", arguments: ["", ".", "..jpg", "jpg ", "unknown", "tar.gz"])
    func unknownNames(name: String) {
        #expect(FileType.all(forFileExtension: name).isEmpty)
    }
}
