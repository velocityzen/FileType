/// A type of file that the library can detect.
///
/// Most cases have the name of the usual file extension, such as ``jpg``. A few have another name,
/// often because a Swift name cannot start with a digit. For example, the case for `7z` files is
/// ``sevenz``. To get the file extension, use ``canonicalFileExtension``. To get all usual
/// extensions of the type, use ``fileExtensions``.
///
/// You can use a case to look up more information:
///
/// ```swift
/// FileType.all(for: .mp3).map(\.mime)  // ["audio/mpeg"]
/// FileType.dataRequirement(for: .docx)  // .fullFile
/// ```
///
/// A later version can add cases. If you use a `switch` over this enumeration, add an
/// `@unknown default` case, so that your code still compiles then.
@nonexhaustive
public enum FileTypeExtension: CaseIterable, Sendable {
    /// Advanced Audio Coding (AAC) audio.
    case aac
    /// Dolby Digital (AC-3) audio.
    case ac3
    /// An ACE archive.
    case ace
    /// An Adobe Illustrator document.
    case ai
    /// Audio Interchange File Format (AIFF) audio.
    case aif
    /// A macOS alias, which points to another file.
    ///
    /// The file extension is `alias`.
    case ali
    /// Adaptive Multi-Rate (AMR) audio.
    case amr
    /// Monkey's Audio.
    case ape
    /// An Android app package.
    case apk
    /// An animated PNG image.
    case apng
    /// An archive of the Unix program `ar`.
    case ar
    /// An ARJ archive.
    case arj
    /// An Apache Arrow data file.
    ///
    /// The file extension is `arrow`.
    case arr
    /// A raw image from a Sony camera.
    case arw
    /// An asar archive, which Electron apps use.
    case asar
    /// An Advanced Systems Format (ASF) file without an audio or video stream that the library knows.
    ///
    /// ASF files with audio are ``wma``, and ASF files with video are ``wmv``.
    case asf
    /// Audio Video Interleave (AVI) video.
    case avi
    /// An AV1 Image File Format (AVIF) image.
    case avif
    /// An Apache Avro data file.
    case avro
    /// A Blender project.
    ///
    /// The file extension is `blend`.
    case ble
    /// A bitmap (BMP) image.
    case bmp
    /// A Better Portable Graphics (BPG) image.
    case bpg
    /// A file compressed with bzip2.
    case bz2
    /// A Microsoft or InstallShield cabinet archive.
    case cab
    /// Apple Core Audio Format (CAF) audio.
    case caf
    /// A Microsoft Compound File Binary (CFB) file, such as a DOC or XLS document or an MSI
    /// installer.
    case cfb
    /// A Microsoft Compiled HTML Help file.
    case chm
    /// A compiled Java class.
    case `class`
    /// A cpio archive.
    case cpio
    /// A raw image from a Canon camera, version 2.
    case cr2
    /// A raw image from a Canon camera, version 3.
    case cr3
    /// A Google Chrome extension.
    case crx
    /// A Windows cursor.
    case cur
    /// A Windows Registry hive.
    case dat
    /// A DICOM medical image.
    case dcm
    /// A Debian package.
    case deb
    /// Direct Stream Digital Interchange File Format (DSDIFF) audio.
    case dff
    /// An Apple disk image.
    case dmg
    /// An Adobe Digital Negative (DNG) raw image.
    case dng
    /// A Microsoft Word document with macros.
    case docm
    /// A Microsoft Word document.
    case docx
    /// A Microsoft Word template with macros.
    case dotm
    /// A Microsoft Word template.
    case dotx
    /// A 3D model compressed with Google Draco.
    case drc
    /// Sony DSD Stream File (DSF) audio.
    case dsf
    /// An AutoCAD drawing.
    case dwg
    /// An Executable and Linkable Format (ELF) file, such as a Linux program.
    case elf
    /// An Embedded OpenType font.
    case eot
    /// An Encapsulated PostScript (EPS) image.
    case eps
    /// An EPUB book.
    case epub
    /// A Windows program.
    case exe
    /// Audio for Adobe Flash Player.
    case f4a
    /// An audiobook for Adobe Flash Player.
    case f4b
    /// Copy-protected video for Adobe Flash Player.
    case f4p
    /// Video for Adobe Flash Player.
    case f4v
    /// An Autodesk FBX 3D model.
    ///
    /// The library detects only the binary form.
    case fbx
    /// Free Lossless Audio Codec (FLAC) audio.
    case flac
    /// A Free Lossless Image Format (FLIF) image.
    case flif
    /// Flash Video (FLV).
    case flv
    /// A Graphics Interchange Format (GIF) image.
    case gif
    /// A glTF 3D model in its binary form.
    case glb
    /// A file compressed with gzip.
    case gz
    /// A High Efficiency Image File Format (HEIF or HEIC) image, or a sequence of images.
    case heic
    /// An ICC color profile.
    case icc
    /// An Apple icon.
    case icns
    /// A Windows icon.
    case ico
    /// An iCalendar file.
    case ics
    /// A Microsoft Smooth Streaming manifest.
    case ism
    /// An ISO 9660 disc image.
    case iso
    /// An Adobe InDesign document.
    case indd
    /// An Impulse Tracker music module.
    case it
    /// A JPEG 2000 codestream, which is image data without a container.
    case j2c
    /// A Java archive.
    case jar
    /// A JPEG 2000 image.
    case jp2
    /// A JPEG image.
    case jpg
    /// A JPEG-LS image.
    case jls
    /// A JMP data file.
    case jmp
    /// A JPEG 2000 compound image.
    case jpm
    /// A JPEG 2000 image with extensions.
    case jpx
    /// A JPEG XL image.
    case jxl
    /// A JPEG XR image.
    case jxr
    /// An Apple Keynote presentation.
    case key
    /// A Khronos texture.
    case ktx
    /// A Windows shortcut.
    case lnk
    /// A file compressed with lzip.
    case lz
    /// A file compressed with LZ4.
    case lz4
    /// An LZH archive.
    case lzh
    /// An HTTP Live Streaming (HLS) playlist.
    ///
    /// The library does not detect other M3U playlists.
    case m3u
    /// MPEG-4 audio.
    case m4a
    /// An MPEG-4 audiobook.
    case m4b
    /// MPEG-4 audio with FairPlay copy protection.
    case m4p
    /// MPEG-4 video in the Apple M4V format.
    case m4v
    /// A Mach-O program or library for Apple platforms.
    case macho
    /// A MIDI file.
    case mid
    /// A Meta Information Encapsulation (MIE) file.
    case mie
    /// Motion JPEG 2000 video.
    case mj2
    /// Matroska audio.
    case mka
    /// Matroska video.
    ///
    /// Matroska files without a video track also have this type if they have no audio track.
    case mkv
    /// A Mobipocket book.
    case mobi
    /// A QuickTime movie.
    case mov
    /// MPEG Audio Layer I (MP1) audio.
    case mp1
    /// MPEG Audio Layer II (MP2) audio.
    case mp2
    /// MPEG Audio Layer III (MP3) audio.
    case mp3
    /// MPEG-4 video.
    ///
    /// ISO media files with an unknown brand also have this type.
    case mp4
    /// An MPEG-DASH manifest.
    case mpd
    /// Musepack audio.
    case mpc
    /// MPEG-1 or MPEG-2 video.
    case mpg
    /// An MPEG-2 transport stream.
    case mts
    /// Material Exchange Format (MXF) video.
    case mxf
    /// A raw image from a Nikon camera.
    case nef
    /// A Nintendo Entertainment System (NES) game.
    case nes
    /// An Apple Numbers spreadsheet.
    case numbers
    /// An OpenDocument drawing.
    case odg
    /// An OpenDocument presentation.
    case odp
    /// An OpenDocument spreadsheet.
    case ods
    /// An OpenDocument text document.
    case odt
    /// FLAC audio in an Ogg file.
    case oga
    /// Vorbis audio in an Ogg file.
    case ogg
    /// Ogg Media (OGM) video.
    case ogm
    /// Theora video in an Ogg file.
    case ogv
    /// An Ogg file with a codec that the library does not know.
    case ogx
    /// An OpenDocument drawing template.
    case otg
    /// Opus audio in an Ogg file.
    case opus
    /// A raw image from an Olympus camera.
    case orf
    /// An OpenType font.
    case otf
    /// An OpenDocument presentation template.
    case otp
    /// An OpenDocument spreadsheet template.
    case ots
    /// An OpenDocument text template.
    case ott
    /// An Apple Pages document.
    case pages
    /// An Apache Parquet data file.
    case parquet
    /// A capture of network packets from libpcap.
    case pcap
    /// A Portable Document Format (PDF) document.
    case pdf
    /// A raw image from a Pentax camera.
    case pef
    /// A message encrypted with Pretty Good Privacy (PGP).
    case pgp
    /// A Portable Network Graphics (PNG) image.
    case png
    /// A Microsoft PowerPoint slide show with macros.
    case ppsm
    /// A Microsoft PowerPoint slide show.
    case ppsx
    /// A Microsoft PowerPoint template with macros.
    case potm
    /// A Microsoft PowerPoint template.
    case potx
    /// A Microsoft Outlook data file.
    case pst
    /// A Microsoft PowerPoint presentation with macros.
    case pptm
    /// A Microsoft PowerPoint presentation.
    case pptx
    /// A PostScript document.
    case ps
    /// An Adobe Photoshop document.
    case psd
    /// Qualcomm PureVoice (QCP) audio.
    case qcp
    /// A raw image from a Fujifilm camera.
    case raf
    /// A RAR archive.
    case rar
    /// An export of the Windows Registry.
    case reg
    /// RealMedia audio or video.
    case rm
    /// An RPM package for Linux.
    case rpm
    /// A Rich Text Format (RTF) document.
    case rtf
    /// A raw image from a Panasonic camera.
    case rw2
    /// A Scream Tracker 3 music module.
    case s3m
    /// An SPSS data file.
    case sav
    /// A 7-Zip archive.
    ///
    /// The file extension is `7z`.
    case sevenz
    /// An Esri shapefile with geographic data.
    case shp
    /// A SketchUp model.
    case skp
    /// Speex audio in an Ogg file.
    case spx
    /// An SQLite database.
    ///
    /// The file extension is `sqlite`.
    case sql
    /// An STL 3D model.
    ///
    /// The library detects only the text form.
    case stl
    /// A Scalable Vector Graphics (SVG) image.
    case svg
    /// An Adobe Flash (SWF) animation.
    case swf
    /// A tar archive.
    case tar
    /// 3GPP2 (3G2) video for mobile phones.
    ///
    /// The file extension is `3g2`.
    case threeg2
    /// 3GPP (3GP) video for mobile phones.
    ///
    /// The file extension is `3gp`.
    case threegp
    /// A 3D Manufacturing Format (3MF) model.
    ///
    /// The file extension is `3mf`.
    case threemf
    /// A Tagged Image File Format (TIFF) image.
    case tif
    /// A collection of TrueType fonts.
    case ttc
    /// A TrueType font.
    case ttf
    /// A vCard contact.
    case vcf
    /// A Microsoft Visio drawing, template or stencil without macros.
    case vsdx
    /// Creative Voice audio.
    case voc
    /// Web Video Text Tracks (WebVTT) subtitles.
    case vtt
    /// A WebAssembly module.
    case wasm
    /// Waveform (WAV) audio, also in the forms RF64 and BW64 for files larger than 4 GB.
    case wav
    /// WebM video.
    case webm
    /// A WebP image.
    case webp
    /// Windows Media Audio (WMA), or other audio in an ASF file.
    case wma
    /// Windows Media Video (WMV), or other video in an ASF file.
    case wmv
    /// A Web Open Font Format (WOFF) font.
    case woff
    /// A Web Open Font Format 2 (WOFF2) font.
    case woff2
    /// WavPack audio.
    case wv
    /// A GIMP image.
    case xcf
    /// A Microsoft Excel workbook with macros.
    case xlsm
    /// A Microsoft Excel workbook.
    case xlsx
    /// A FastTracker 2 music module.
    case xm
    /// An XML document.
    case xml
    /// A Firefox add-on.
    case xpi
    /// A Microsoft Excel template with macros.
    case xltm
    /// A Microsoft Excel template.
    case xltx
    /// A file compressed with XZ.
    case xz
    /// A file compressed with the Unix program `compress`.
    case Z
    /// A ZIP archive.
    ///
    /// Documents and packages that are ZIP archives have their own cases, such as ``docx`` and
    /// ``apk``.
    case zip
    /// A file compressed with Zstandard.
    case zst
}

extension FileTypeExtension {
    /// The usual file extension of the type, without a dot.
    ///
    /// ```swift
    /// FileTypeExtension.jpg.canonicalFileExtension  // "jpg"
    /// FileTypeExtension.sevenz.canonicalFileExtension  // "7z"
    /// ```
    public var canonicalFileExtension: String {
        FileType.all(for: self).first?.ext ?? String(describing: self)
    }
}
