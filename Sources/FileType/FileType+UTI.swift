#if canImport(UniformTypeIdentifiers)
    import UniformTypeIdentifiers

    extension FileType {
        private static let fileTypesByMIME = Dictionary(grouping: all, by: \.mime)

        /// The types that the names of a `UTType` do not identify.
        ///
        /// The MIME type of `mpeg4Audio` is also that of an audiobook, and its file extension is
        /// that of a video. The only name of a transport stream is the file extension `ts`, which
        /// TypeScript also has.
        private static let extensionsByUTType: [UTType: FileTypeExtension] = [
            .mpeg4Audio: .m4a, .mpeg2TransportStream: .mts,
        ]

        /// Returns the file type for a uniform type identifier.
        ///
        /// This function does not read a file. It looks up the MIME type and the file extension
        /// that the system has for the identifier:
        ///
        /// ```swift
        /// FileType.detect(uti: "public.jpeg")?.ext  // "jpg"
        /// ```
        ///
        /// - Parameter identifier: A uniform type identifier, such as `public.jpeg` or
        ///   `com.adobe.pdf`.
        /// - Returns: The file type, or `nil` if the system does not know the identifier or the
        ///   library does not know the type.
        public static func detect(uti identifier: String) -> FileType? {
            guard let utType = UTType(identifier) else {
                return nil
            }

            return detect(utType: utType)
        }

        /// Returns the file type for a `UTType`.
        ///
        /// This function does not read a file. It looks up the MIME types of the `UTType`. If the
        /// library does not know them, it looks up the file extensions. The preferred names come
        /// first:
        ///
        /// ```swift
        /// FileType.detect(utType: .png)?.mime  // "image/png"
        /// ```
        ///
        /// - Parameter utType: The type to look up.
        /// - Returns: The file type, or `nil` if the library does not know the type.
        public static func detect(utType: UTType) -> FileType? {
            if let type = extensionsByUTType[utType] {
                return all(for: type).first
            }
            return type(
                withMIMETypes: utType.names(.mimeType, first: utType.preferredMIMEType),
                extensions: utType.names(
                    .filenameExtension,
                    first: utType.preferredFilenameExtension
                )
            )
        }

        /// Returns the file type for the names that a system has for a type.
        ///
        /// Several file types can have the same MIME type, so the file extension decides between
        /// them.
        ///
        /// - Parameters:
        ///   - mimeTypes: The MIME types, with the most important one first.
        ///   - extensions: The file extensions, with the most important one first.
        /// - Returns: The file type, or `nil` if the library knows none of the names.
        static func type(withMIMETypes mimeTypes: [String], extensions: [String]) -> FileType? {
            guard let candidates = mimeTypes.lazy.compactMap({ fileTypesByMIME[$0] }).first else {
                return extensions.lazy.compactMap(mostGeneralType(withExtension:)).first
            }
            let match = extensions.lazy
                .compactMap { ext in candidates.first { $0.ext == ext } }
                .first
            return match ?? candidates.first
        }
    }

    extension UTType {
        /// Returns the names of one kind that the type has, with the preferred one first.
        fileprivate func names(_ kind: UTTagClass, first preferred: String?) -> [String] {
            [preferred].compactMap(\.self) + (tags[kind] ?? [])
        }
    }
#endif
