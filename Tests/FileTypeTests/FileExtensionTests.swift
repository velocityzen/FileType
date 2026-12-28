import Testing

#if os(macOS)
    import UniformTypeIdentifiers
#endif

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
            (.audio, "mp3 flac ogg oga opus wav aif aiff aifc m4a m4b m4p ape wv wma"),
            (.video, "mp4 m4v mov mkv webm avi wmv f4v f4p"),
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

    #if os(macOS)
        /// The extensions of media files that macOS puts in another group.
        ///
        /// Audio for Adobe Flash Player has the same system type as its video. The library does not
        /// see the difference between Matroska audio and Matroska video.
        private static let exceptions: Set = ["f4a", "f4b", "mka"]

        @Test("macOS puts the extensions of media files in the same groups")
        func agreesWithMacOS() {
            let mediaTypes = [.image, .audio, .video].flatMap(FileType.all(for:))
            let groupsByName = Dictionary(
                uniqueKeysWithValues: Set(mediaTypes.flatMap(\.type.fileExtensions)).map { name in
                    (name, Self.systemGroups(ofExtension: name))
                }
            )
            // macOS does not know every extension, and installed apps can add more
            let knownGroups = groupsByName.filter { !$0.value.isEmpty }
            #expect(
                Set(knownGroups.keys).isSuperset(of: ["jpg", "heic", "mp3", "m4p", "mp4", "mov"])
            )

            for (name, systemGroups) in knownGroups where !Self.exceptions.contains(name) {
                let groups = Set(FileType.all(forFileExtension: name).map(\.mimeGroup))
                #expect(!groups.isDisjoint(with: systemGroups), "\(name)")
            }
        }

        /// Returns the groups of all system types with an extension, or an empty set if macOS does
        /// not know it as the extension of a media file.
        private static func systemGroups(ofExtension name: String) -> Set<FileTypeMIMEGroup> {
            let types = UTType.types(tag: name, tagClass: .filenameExtension, conformingTo: nil)
            return Set(
                types.compactMap { type in
                    if type.conforms(to: .image) {
                        return .image
                    }
                    if type.conforms(to: .audio) {
                        return .audio
                    }
                    return type.conforms(to: .audiovisualContent) ? .video : nil
                }
            )
        }
    #endif
}
