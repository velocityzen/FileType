#if canImport(UniformTypeIdentifiers)
    import UniformTypeIdentifiers

    extension FileType {
        private static let fileTypesByMIME: [String: [FileType]] = {
            Dictionary(grouping: all, by: \.mime)
        }()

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
        /// This function does not read a file. It looks up the preferred MIME type of the `UTType`.
        /// If the library does not know the MIME type, it looks up the preferred file extension:
        ///
        /// ```swift
        /// FileType.detect(utType: .png)?.mime  // "image/png"
        /// ```
        ///
        /// - Parameter utType: The type to look up.
        /// - Returns: The file type, or `nil` if the library does not know the type.
        public static func detect(utType: UTType) -> FileType? {
            let ext = utType.preferredFilenameExtension
            let mime = utType.preferredMIMEType

            // Several file types can have the same MIME type, so the extension decides between them
            if let mime, let candidates = fileTypesByMIME[mime] {
                if let ext, let match = candidates.first(where: { $0.ext == ext }) {
                    return match
                }

                return candidates.first
            }

            return ext.flatMap(mostGeneralType(withExtension:))
        }
    }
#endif
