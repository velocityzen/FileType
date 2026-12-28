# FileType

FileType is a Swift library that detects the type of a file from its content, not from its name. It knows more than 180 types, such as images, audio, video, documents and archives.

The library started as a Swift port of [file-type](https://github.com/sindresorhus/file-type). The [API documentation](https://swiftpackageindex.com/velocityzen/FileType/documentation/filetype) is on the Swift Package Index.

## Requirements

- Swift 6.4 or later
- macOS, iOS, tvOS, watchOS or visionOS 27 or later, or Linux

If you need an older system, use version 2.2.1. It supports macOS 11, iOS 14 and later.

## Installation

Add the package to your `Package.swift`:

```swift
dependencies: [
    .package(url: "https://github.com/velocityzen/FileType", from: "3.0.0")
]
```

Then add the library to your target:

```swift
.target(
    name: "MyApp",
    dependencies: [
        .product(name: "FileType", package: "FileType")
    ]
)
```

On Linux, the library also needs the zlib headers. The official Swift images include them. On Debian and Ubuntu, install the package `zlib1g-dev`.

## Detect the type of a file

To detect the type of a file on disk, call `FileType.read(from:)`. It takes the URL of a file and returns a `Result`:

```swift
import FileType

let url = URL(filePath: "/path/to/photo.jpg")

switch FileType.read(from: url) {
    case .success(let fileType?): print(fileType.ext, fileType.mime)  // jpg image/jpeg
    case .success(nil): print("The type is not known")
    case .failure(let error): print(error.localizedDescription)
}
```

If your code already opened the file, pass the `FileHandle` instead of the URL. The function always starts at the first byte of the file, and it does not change the offset of the handle.

If your code reads the file with the [Bytes](https://github.com/velocityzen/Bytes) package, pass its `ByteReader`. The type and your own parser then share one reader, so the start of the file is loaded only once:

```swift
import Bytes
import FileType

let withFile = ByteReader.file(at: "/path/to/photo.png")
let size = withFile { reader in
    FileType.read(from: reader).flatMap { fileType in
        fileType?.type == .png ? pngSize(in: reader.limited(to: 1_000_000)) : .success(nil)
    }
}
```

In this example, `pngSize(in:)` is your own parser. The search for the type counts against the read limit of the reader, so `limited(to:)` gives the parser a limit of its own. If the reader cannot get the bytes, you get its `ByteReaderError`.

If the bytes are already in memory, call `FileType.detect(in:)`:

```swift
let fileType = FileType.detect(in: data)

fileType?.type == .jpg  // true
```

## Limit the search to some types

If you know what you are looking for, pass one or more MIME groups. A MIME group is the first part of a MIME type, such as `image` in `image/jpeg`. The result is then `nil` if the type of the file is not in these groups. For such a file, the search is usually faster:

```swift
let image = FileType.detect(in: data, matching: .image)
let media = FileType.read(from: url, matching: [.audio, .video])
```

## How much of a file the library reads

The library reads only the parts of a file that identify its type. Because of this, a large file does not take more memory than a small one.

| Type of file | What the library reads |
| --- | --- |
| Most types | The first 4 KB |
| Text files that start like XML or like an M3U playlist | The first 16 KB |
| ZIP archives, and types that are ZIP archives, such as DOCX, EPUB, Pages and JAR | The start, the list of entries at the end, and a small part of at most three entries |
| PDF | The file from its start, in parts of 64 KB to 1 MB, until the library finds the text that identifies an Adobe Illustrator document |
| PNG, TIFF, ASF, Matroska and asar | The start, and the headers that the start points to |
| Apple disk images, and files compressed with bzip2 or XZ | The start, and the last 512 bytes |
| ISO disc images | The first 4 KB, and 6 bytes at an offset of 32 KB |
| Files that the library does not know | The first 4 KB, 6 bytes at an offset of 32 KB, and the last 512 bytes |

If the list of entries in a ZIP archive is larger than about 16 MB, the type is `zip`.

The library searches only the first 1 GB of a PDF file. If the text of an Adobe Illustrator document comes later, the type is `pdf`.

If you download a file, you often want to know its type before the download ends. `FileType.dataRequirement(for:)` tells you how many bytes you need:

```swift
switch FileType.dataRequirement(for: .webm) {
    case .prefix(let count): print("Download \(count) bytes")
    case .fullFile: print("Download the whole file")
}
```

The result `.fullFile` means that the complete file must be available, because the bytes that identify the type can be anywhere in it. It does not mean that the file must be in memory: `FileType.read(from:)` still reads the file only in small parts.

The result is also enough to exclude more exact types that start with the same bytes. For example, a Word document is also a ZIP archive, so the result for `zip` is the full file.

Some audio files start with an ID3 header, which contains tags and often a cover image. If a file has such a header, add the size of the header to the prefix.

## Damaged files

If a file is damaged, the result is a type or `nil`. A damaged or hostile file cannot crash your app, and it cannot keep the library busy without end. The property tests make sure of this with damaged copies of each sample file.

Some damaged files still have a type:

- If the first part of a PNG is damaged after its signature, the type is `png`. The library then cannot find out whether the image is animated.
- If an MP3 file has extra bytes between its ID3 header and its audio, the type is `mp3`. The library searches the first 4 KB after the header for two MP3 frames in a row.
- If a file ends inside its ID3 header, `FileType.read(from:)` gives the type `mp3`. The usual reason is a download that stopped inside the cover image. `FileType.detect(in:)` gives `nil`, because the data can be the first part of a file.

You get a `FileTypeReadError` only if the system cannot read the file. It has the reason in words, and the error code of the system if there is one:

```swift
switch FileType.read(from: url) {
    case .success(let fileType): print(fileType?.mime ?? "unknown")
    case .failure(let error) where error.code == .ENOENT: print("There is no such file")
    case .failure(let error): print(error.localizedDescription)
}
```

## Uniform type identifiers

On Apple platforms, you can also look up a file type from a `UTType` or from its identifier. These functions do not read a file:

```swift
import FileType
import UniformTypeIdentifiers

FileType.detect(utType: .png)?.ext  // "png"
FileType.detect(uti: "public.jpeg")?.ext  // "jpg"
```

## API overview

| API | What it gives you |
| --- | --- |
| `FileType.read(from:matching:)` | The type of a file at a URL, of an open `FileHandle` or of a `ByteReader`, as a `Result` |
| `FileTypeReadError` | The reason why the system cannot read a file |
| `FileType.detect(in:matching:)` | The type of the bytes in `Data` |
| `FileType.detect(uti:)` and `FileType.detect(utType:)` | The type for a uniform type identifier, on Apple platforms |
| `FileType.all(for:)` | All file types for an enumeration case or in a MIME group |
| `FileType.dataRequirement(for:)` | The part of a file that is necessary to detect a type or a MIME group |
| `FileType.minimumPrefixBytes(for:)` | The number of bytes at the start of a file that can rule out a type or a MIME group |
| `FileType.mimeGroup` | The MIME group of a file type |
| `FileType.all(forFileExtension:)` | The file types that a file extension can mean, for example to choose files before you open them |
| `FileTypeExtension.canonicalFileExtension` | The usual file extension of a type |
| `FileTypeExtension.fileExtensions` | All usual file extensions of a type, such as `jpg`, `jpeg`, `jpe` and `jfif` |

The parameter `matching:` is optional.

## Update from version 3.0.0

Some files now have another type. The [release notes](https://github.com/velocityzen/FileType/releases/tag/3.1.0) list all changes.

- If your code looks for the type `asf`, also look for `wma` and `wmv`. A file with audio now has the type `wma`, and a file with video has the type `wmv`.
- If your code looks for audio in files of the type `mkv`, look for `mka`. A Matroska file with audio and without video now has this type.
- If your code looks for videos, it does not find `m4p` files any more. They are protected music, and their MIME type is now `audio/mp4`.
- If your code looks for images, prepare it for the type `svg`. An SVG image is a text file, and the image functions of the system cannot read it. In version 3.0.0, it had the type `xml` or no type.
- If your code looks for the type `tif`, also look for `pef`. A raw image from a Pentax camera now has this type.
- If your code uses `dataRequirement(for:)`, prepare it for new values. The result is now also `.fullFile` for ASF, MKV, NEF, bzip2, XZ and the groups `audio` and `video`. The prefix is longer for MP3, MP4, HEIC, AVIF, SWF, ICO and CUR.

## Migrate from version 2

These changes come with version 3.0.0. After them, also read the section about the update from version 3.0.0.

- Replace `detect(contentsOf:)` and `detect(using:)` with `read(from:)`. The old functions still work, but they are deprecated. They throw the error that `read(from:)` returns.
- Replace `getFor(data:)` with `detect(in:)`, and `getFor(type:)` with `all(for:)`. Version 3 does not have the old functions.
- Replace `getBytesCountFor(type:)` and `getBytesCountFor(types:)` with `minimumPrefixBytes(for:)`. Version 3 does not have the old functions.
- If your code moves a `FileHandle` back to its start after a detection, remove that step. In version 2, a detection changed the offset of the handle. In version 3, the offset stays the same.
- If your code uses `dataRequirement(for:)`, prepare it for new values. The result is now `.fullFile` for PNG, APNG, DNG, ARW, TIFF, PDF, ZIP, DMG and the group `image`. The prefix is longer for MKV, WebM, M3U, MPD, ISM, XML, MP4, 3GP, JPEG and some other types. In version 2, the prefix was too short for some files, or it gave a type that was too general.
- If your code has a `switch` over all cases of `FileTypeExtension` or `FileTypeMIMEGroup`, add an `@unknown default` case. A later version can then add file types, and your code still compiles.
- If your code detects a file from its first bytes only, use the new values of `dataRequirement(for:)`. The library now needs more bytes for BMP, GIF, EXE, bzip2, ARJ, SQLite, Monkey's Audio and MPEG transport streams, and the full file for DMG. In version 2, some texts and tar archives had one of these types by mistake.
- If your code passes `matching:`, a file with a type in another group now always gives `nil`. In version 2, a search for videos returned `mp4` for a HEIC image.

## Supported file types

- [`3g2`](https://en.wikipedia.org/wiki/3GP_and_3G2#3G2) - 3GPP2 (3G2) video for mobile phones
- [`3gp`](https://en.wikipedia.org/wiki/3GP_and_3G2#3GP) - 3GPP (3GP) video for mobile phones
- [`3mf`](https://en.wikipedia.org/wiki/3D_Manufacturing_Format) - 3D Manufacturing Format (3MF) model
- [`7z`](https://en.wikipedia.org/wiki/7z) - 7-Zip archive
- [`aac`](https://en.wikipedia.org/wiki/Advanced_Audio_Coding) - Advanced Audio Coding (AAC) audio
- [`ac3`](https://www.atsc.org/standard/a522012-digital-audio-compression-ac-3-e-ac-3-standard-12172012/) - Dolby Digital (AC-3) audio
- [`ace`](https://en.wikipedia.org/wiki/ACE_(compressed_file_format)) - ACE archive
- [`ai`](https://en.wikipedia.org/wiki/Adobe_Illustrator_Artwork) - Adobe Illustrator document
- [`aif`](https://en.wikipedia.org/wiki/Audio_Interchange_File_Format) - Audio Interchange File Format (AIFF) audio
- [`alias`](https://en.wikipedia.org/wiki/Alias_%28Mac_OS%29) - macOS alias, which points to another file
- [`amr`](https://en.wikipedia.org/wiki/Adaptive_Multi-Rate_audio_codec) - Adaptive Multi-Rate (AMR) audio
- [`ape`](https://en.wikipedia.org/wiki/Monkey%27s_Audio) - Monkey's Audio
- [`apk`](https://en.wikipedia.org/wiki/Apk_(file_format)) - Android app package
- [`apng`](https://en.wikipedia.org/wiki/APNG) - Animated PNG image ([image details](https://freewebptojpg.com/mime/image/apng))
- [`ar`](<https://en.wikipedia.org/wiki/Ar_(Unix)>) - Archive of the Unix program `ar`
- [`arj`](https://en.wikipedia.org/wiki/ARJ) - ARJ archive
- [`arrow`](https://arrow.apache.org) - Apache Arrow data file
- [`arw`](https://en.wikipedia.org/wiki/Raw_image_format#ARW) - Raw image from a Sony camera ([image details](https://freewebptojpg.com/mime/image/sony-arw))
- [`asar`](https://github.com/electron/asar) - Asar archive, which Electron apps use
- [`asf`](https://en.wikipedia.org/wiki/Advanced_Systems_Format) - Advanced Systems Format (ASF) file without a known audio or video stream
- [`avi`](https://en.wikipedia.org/wiki/Audio_Video_Interleave) - Audio Video Interleave (AVI) video
- [`avif`](<https://en.wikipedia.org/wiki/AV1#AV1_Image_File_Format_(AVIF)>) - AV1 Image File Format (AVIF) image ([image details](https://freewebptojpg.com/mime/image/avif))
- [`avro`](https://avro.apache.org) - Apache Avro data file
- [`blend`](https://wiki.blender.org/index.php/Dev:Source/Architecture/File_Format) - Blender project
- [`bmp`](https://en.wikipedia.org/wiki/BMP_file_format) - Bitmap (BMP) image ([image details](https://freewebptojpg.com/mime/image/bmp))
- [`bpg`](https://bellard.org/bpg/) - Better Portable Graphics (BPG) image ([image details](https://freewebptojpg.com/mime/image/bpg))
- [`bz2`](https://en.wikipedia.org/wiki/Bzip2) - File compressed with bzip2
- [`cab`](<https://en.wikipedia.org/wiki/Cabinet_(file_format)>) - Microsoft or InstallShield cabinet archive
- [`caf`](https://en.wikipedia.org/wiki/Core_Audio_Format) - Apple Core Audio Format (CAF) audio
- [`cfb`](https://en.wikipedia.org/wiki/Compound_File_Binary_Format) - Microsoft Compound File Binary (CFB) file, such as a DOC or XLS document or an MSI installer
- [`chm`](https://en.wikipedia.org/wiki/Microsoft_Compiled_HTML_Help) - Microsoft Compiled HTML Help file
- [`class`](https://en.wikipedia.org/wiki/Java_class_file) - Compiled Java class
- [`cpio`](https://en.wikipedia.org/wiki/Cpio) - Cpio archive
- [`cr2`](https://fileinfo.com/extension/cr2) - Raw image from a Canon camera, version 2 ([image details](https://freewebptojpg.com/mime/image/canon-cr2))
- [`cr3`](https://fileinfo.com/extension/cr3) - Raw image from a Canon camera, version 3 ([image details](https://freewebptojpg.com/mime/image/canon-cr3))
- [`crx`](https://developer.chrome.com/extensions/crx) - Google Chrome extension
- [`cur`](<https://en.wikipedia.org/wiki/ICO_(file_format)>) - Windows cursor ([image details](https://freewebptojpg.com/mime/image/cur))
- [`dat`](https://en.wikipedia.org/wiki/Windows_Registry) - Windows Registry hive
- [`dcm`](https://en.wikipedia.org/wiki/DICOM#Data_format) - DICOM medical image ([image details](https://freewebptojpg.com/mime/image/dicom-rle))
- [`deb`](<https://en.wikipedia.org/wiki/Deb_(file_format)>) - Debian package
- [`dff`](https://en.wikipedia.org/wiki/Direct_Stream_Digital) - Direct Stream Digital Interchange File Format (DSDIFF) audio
- [`dmg`](https://en.wikipedia.org/wiki/Apple_Disk_Image) - Apple disk image
- [`dng`](https://en.wikipedia.org/wiki/Digital_Negative) - Adobe Digital Negative (DNG) raw image ([image details](https://freewebptojpg.com/mime/image/dng))
- [`docm`](https://en.wikipedia.org/wiki/Office_Open_XML) - Microsoft Word document with macros
- [`docx`](https://en.wikipedia.org/wiki/Office_Open_XML) - Microsoft Word document
- [`dotm`](https://en.wikipedia.org/wiki/Office_Open_XML) - Microsoft Word template with macros
- [`dotx`](https://en.wikipedia.org/wiki/Office_Open_XML) - Microsoft Word template
- [`drc`](https://google.github.io/draco/) - 3D model compressed with Google Draco
- [`dsf`](https://dsd-guide.com/sites/default/files/white-papers/DSFFileFormatSpec_E.pdf) - Sony DSD Stream File (DSF) audio
- [`dwg`](https://en.wikipedia.org/wiki/.dwg) - AutoCAD drawing
- [`elf`](https://en.wikipedia.org/wiki/Executable_and_Linkable_Format) - Executable and Linkable Format (ELF) file, such as a Linux program
- [`eot`](https://en.wikipedia.org/wiki/Embedded_OpenType) - Embedded OpenType font
- [`eps`](https://en.wikipedia.org/wiki/Encapsulated_PostScript) - Encapsulated PostScript (EPS) image
- [`epub`](https://en.wikipedia.org/wiki/EPUB) - EPUB book
- [`exe`](https://en.wikipedia.org/wiki/.exe) - Windows program
- [`f4a`](https://en.wikipedia.org/wiki/Flash_Video) - Audio for Adobe Flash Player
- [`f4b`](https://en.wikipedia.org/wiki/Flash_Video) - Audiobook for Adobe Flash Player
- [`f4p`](https://en.wikipedia.org/wiki/Flash_Video) - Copy-protected video for Adobe Flash Player
- [`f4v`](https://en.wikipedia.org/wiki/Flash_Video) - Video for Adobe Flash Player
- [`fbx`](https://en.wikipedia.org/wiki/FBX) - Autodesk FBX 3D model, only in its binary form
- [`flac`](https://en.wikipedia.org/wiki/FLAC) - Free Lossless Audio Codec (FLAC) audio
- [`flif`](https://en.wikipedia.org/wiki/Free_Lossless_Image_Format) - Free Lossless Image Format (FLIF) image ([image details](https://freewebptojpg.com/mime/image/flif))
- [`flv`](https://en.wikipedia.org/wiki/Flash_Video) - Flash Video (FLV)
- [`gif`](https://en.wikipedia.org/wiki/GIF) - Graphics Interchange Format (GIF) image ([image details](https://freewebptojpg.com/mime/image/gif))
- [`glb`](https://github.com/KhronosGroup/glTF) - GlTF 3D model in its binary form
- [`gz`](https://en.wikipedia.org/wiki/Gzip) - File compressed with gzip
- [`heic`](https://nokiatech.github.io/heif/technical.html) - High Efficiency Image File Format (HEIF or HEIC) image, or a sequence of images ([image details](https://freewebptojpg.com/mime/image/heic))
- [`icc`](https://en.wikipedia.org/wiki/ICC_profile) - ICC color profile
- [`icns`](https://en.wikipedia.org/wiki/Apple_Icon_Image_format) - Apple icon ([image details](https://freewebptojpg.com/mime/image/apple-icns))
- [`ico`](<https://en.wikipedia.org/wiki/ICO_(file_format)>) - Windows icon ([image details](https://freewebptojpg.com/mime/image/ico))
- [`ics`](https://en.wikipedia.org/wiki/ICalendar#Data_format) - iCalendar file
- [`indd`](https://en.wikipedia.org/wiki/Adobe_InDesign#File_format) - Adobe InDesign document
- [`ism`](https://learn.microsoft.com/en-us/previous-versions/iis/smooth-streaming-client/iis-smooth-streaming-client-manifest-smoothstreamingmedia-element) - Microsoft Smooth Streaming manifest
- [`iso`](https://en.wikipedia.org/wiki/ISO_9660) - ISO 9660 disc image
- [`it`](https://wiki.openmpt.org/Manual:_Module_formats#The_Impulse_Tracker_format_.28.it.29) - Impulse Tracker music module
- [`j2c`](https://en.wikipedia.org/wiki/JPEG_2000) - JPEG 2000 codestream, which is image data without a container ([image details](https://freewebptojpg.com/mime/image/j2c))
- [`jar`](https://en.wikipedia.org/wiki/JAR_(file_format)) - Java archive
- [`jls`](https://en.wikipedia.org/wiki/JPEG-LS) - JPEG-LS image ([image details](https://freewebptojpg.com/mime/image/jpeg-ls))
- [`jmp`](https://www.jmp.com) - JMP data file
- [`jp2`](https://en.wikipedia.org/wiki/JPEG_2000) - JPEG 2000 image ([image details](https://freewebptojpg.com/mime/image/jpeg-2000))
- [`jpg`](https://en.wikipedia.org/wiki/JPEG) - JPEG image ([image details](https://freewebptojpg.com/mime/image/jpeg))
- [`jpm`](https://en.wikipedia.org/wiki/JPEG_2000) - JPEG 2000 compound image ([image details](https://freewebptojpg.com/mime/image/jpm))
- [`jpx`](https://en.wikipedia.org/wiki/JPEG_2000) - JPEG 2000 image with extensions ([image details](https://freewebptojpg.com/mime/image/jpx))
- [`jxl`](https://en.wikipedia.org/wiki/JPEG_XL) - JPEG XL image ([image details](https://freewebptojpg.com/mime/image/jxl))
- [`jxr`](https://en.wikipedia.org/wiki/JPEG_XR) - JPEG XR image ([image details](https://freewebptojpg.com/mime/image/jxr))
- [`key`](<https://en.wikipedia.org/wiki/Keynote_(presentation_software)>) - Apple Keynote presentation
- [`ktx`](https://www.khronos.org/opengles/sdk/tools/KTX/file_format_spec/) - Khronos texture ([image details](https://freewebptojpg.com/mime/image/ktx))
- [`lnk`](https://en.wikipedia.org/wiki/Shortcut_%28computing%29#Microsoft_Windows) - Windows shortcut
- [`lz`](https://en.wikipedia.org/wiki/Lzip) - File compressed with lzip
- [`lz4`](https://en.wikipedia.org/wiki/LZ4_(compression_algorithm)) - File compressed with LZ4
- [`lzh`](<https://en.wikipedia.org/wiki/LHA_(file_format)>) - LZH archive
- [`m3u`](https://en.wikipedia.org/wiki/M3U) - HTTP Live Streaming (HLS) playlist, but no other M3U playlists
- [`m4a`](https://en.wikipedia.org/wiki/M4A) - MPEG-4 audio
- [`m4b`](https://en.wikipedia.org/wiki/M4B) - MPEG-4 audiobook
- [`m4p`](https://en.wikipedia.org/wiki/MPEG-4_Part_14#Filename_extensions) - MPEG-4 audio with FairPlay copy protection
- [`m4v`](https://en.wikipedia.org/wiki/M4V) - MPEG-4 video in the Apple M4V format
- [`macho`](https://en.wikipedia.org/wiki/Mach-O) - Mach-O program or library for Apple platforms
- [`mid`](https://en.wikipedia.org/wiki/MIDI) - MIDI file
- [`mie`](https://en.wikipedia.org/wiki/Sidecar_file) - Meta Information Encapsulation (MIE) file
- [`mj2`](https://en.wikipedia.org/wiki/Motion_JPEG_2000) - Motion JPEG 2000 video
- [`mka`](https://en.wikipedia.org/wiki/Matroska) - Matroska audio
- [`mkv`](https://en.wikipedia.org/wiki/Matroska) - Matroska video, or a Matroska file without audio and video
- [`mobi`](https://en.wikipedia.org/wiki/Mobipocket) - Mobipocket book
- [`mov`](https://en.wikipedia.org/wiki/QuickTime_File_Format) - QuickTime movie
- [`mp1`](https://en.wikipedia.org/wiki/MPEG-1_Audio_Layer_I) - MPEG Audio Layer I (MP1) audio
- [`mp2`](https://en.wikipedia.org/wiki/MPEG-1_Audio_Layer_II) - MPEG Audio Layer II (MP2) audio
- [`mp3`](https://en.wikipedia.org/wiki/MP3) - MPEG Audio Layer III (MP3) audio
- [`mp4`](https://en.wikipedia.org/wiki/MPEG-4_Part_14#Filename_extensions) - MPEG-4 video
- [`mpc`](https://en.wikipedia.org/wiki/Musepack) - Musepack audio
- [`mpd`](https://en.wikipedia.org/wiki/Dynamic_Adaptive_Streaming_over_HTTP) - MPEG-DASH manifest
- [`mpg`](https://en.wikipedia.org/wiki/MPEG-1) - MPEG-1 or MPEG-2 video
- [`mts`](https://en.wikipedia.org/wiki/.m2ts) - MPEG-2 transport stream
- [`mxf`](https://en.wikipedia.org/wiki/Material_Exchange_Format) - Material Exchange Format (MXF) video
- [`nef`](https://www.nikonusa.com/en/learn-and-explore/a/products-and-innovation/nikon-electronic-format-nef.html) - Raw image from a Nikon camera ([image details](https://freewebptojpg.com/mime/image/nikon-nef))
- [`nes`](https://fileinfo.com/extension/nes) - Nintendo Entertainment System (NES) game
- [`numbers`](<https://en.wikipedia.org/wiki/Numbers_(spreadsheet)>) - Apple Numbers spreadsheet
- [`odg`](https://en.wikipedia.org/wiki/OpenDocument) - OpenDocument drawing
- [`odp`](https://en.wikipedia.org/wiki/OpenDocument) - OpenDocument presentation
- [`ods`](https://en.wikipedia.org/wiki/OpenDocument) - OpenDocument spreadsheet
- [`odt`](https://en.wikipedia.org/wiki/OpenDocument) - OpenDocument text document
- [`oga`](https://en.wikipedia.org/wiki/Ogg) - FLAC audio in an Ogg file
- [`ogg`](https://en.wikipedia.org/wiki/Ogg) - Vorbis audio in an Ogg file
- [`ogm`](https://en.wikipedia.org/wiki/Ogg) - Ogg Media (OGM) video
- [`ogv`](https://en.wikipedia.org/wiki/Ogg) - Theora video in an Ogg file
- [`ogx`](https://en.wikipedia.org/wiki/Ogg) - Ogg file with a codec that the library does not know
- [`opus`](<https://en.wikipedia.org/wiki/Opus_(audio_format)>) - Opus audio in an Ogg file
- [`orf`](https://en.wikipedia.org/wiki/ORF_format) - Raw image from an Olympus camera ([image details](https://freewebptojpg.com/mime/image/olympus-orf))
- [`otf`](https://en.wikipedia.org/wiki/OpenType) - OpenType font
- [`otg`](https://en.wikipedia.org/wiki/OpenDocument) - OpenDocument drawing template
- [`otp`](https://en.wikipedia.org/wiki/OpenDocument) - OpenDocument presentation template
- [`ots`](https://en.wikipedia.org/wiki/OpenDocument) - OpenDocument spreadsheet template
- [`ott`](https://en.wikipedia.org/wiki/OpenDocument) - OpenDocument text template
- [`pages`](<https://en.wikipedia.org/wiki/Pages_(word_processor)>) - Apple Pages document
- [`parquet`](https://parquet.apache.org) - Apache Parquet data file
- [`pcap`](https://wiki.wireshark.org/Development/LibpcapFileFormat) - Capture of network packets from libpcap
- [`pdf`](https://en.wikipedia.org/wiki/Portable_Document_Format) - Portable Document Format (PDF) document
- [`pef`](https://fileinfo.com/extension/pef) - Raw image from a Pentax camera
- [`pgp`](https://en.wikipedia.org/wiki/Pretty_Good_Privacy) - Message encrypted with Pretty Good Privacy (PGP)
- [`png`](https://en.wikipedia.org/wiki/Portable_Network_Graphics) - Portable Network Graphics (PNG) image ([image details](https://freewebptojpg.com/mime/image/png))
- [`potm`](https://en.wikipedia.org/wiki/Office_Open_XML) - Microsoft PowerPoint template with macros
- [`potx`](https://en.wikipedia.org/wiki/Office_Open_XML) - Microsoft PowerPoint template
- [`ppsm`](https://en.wikipedia.org/wiki/Office_Open_XML) - Microsoft PowerPoint slide show with macros
- [`ppsx`](https://en.wikipedia.org/wiki/Office_Open_XML) - Microsoft PowerPoint slide show
- [`pptm`](https://en.wikipedia.org/wiki/Office_Open_XML) - Microsoft PowerPoint presentation with macros
- [`pptx`](https://en.wikipedia.org/wiki/Office_Open_XML) - Microsoft PowerPoint presentation
- [`ps`](https://en.wikipedia.org/wiki/Postscript) - PostScript document
- [`psd`](https://en.wikipedia.org/wiki/Adobe_Photoshop#File_format) - Adobe Photoshop document ([image details](https://freewebptojpg.com/mime/image/psd))
- [`pst`](https://en.wikipedia.org/wiki/Personal_Storage_Table) - Microsoft Outlook data file
- [`qcp`](https://en.wikipedia.org/wiki/QCP) - Qualcomm PureVoice (QCP) audio
- [`raf`](https://en.wikipedia.org/wiki/Raw_image_format) - Raw image from a Fujifilm camera ([image details](https://freewebptojpg.com/mime/image/fuji-raf))
- [`rar`](<https://en.wikipedia.org/wiki/RAR_(file_format)>) - RAR archive
- [`reg`](https://en.wikipedia.org/wiki/Windows_Registry) - Export of the Windows Registry
- [`rm`](https://en.wikipedia.org/wiki/RealMedia) - RealMedia audio or video
- [`rpm`](https://fileinfo.com/extension/rpm) - RPM package for Linux
- [`rtf`](https://en.wikipedia.org/wiki/Rich_Text_Format) - Rich Text Format (RTF) document
- [`rw2`](https://en.wikipedia.org/wiki/Raw_image_format) - Raw image from a Panasonic camera ([image details](https://freewebptojpg.com/mime/image/Panasonic-raw-(rw2)))
- [`s3m`](https://wiki.openmpt.org/Manual:_Module_formats#The_ScreamTracker_3_format_.28.s3m.29) - Scream Tracker 3 music module
- [`sav`](https://en.wikipedia.org/wiki/IBM_SPSS_Statistics) - SPSS data file
- [`shp`](https://en.wikipedia.org/wiki/Shapefile) - Esri shapefile with geographic data
- [`skp`](https://en.wikipedia.org/wiki/SketchUp) - SketchUp model
- [`spx`](https://en.wikipedia.org/wiki/Ogg) - Speex audio in an Ogg file
- [`sqlite`](https://www.sqlite.org/fileformat2.html) - SQLite database
- [`stl`](<https://en.wikipedia.org/wiki/STL_(file_format)>) - STL 3D model, only in its text form
- [`svg`](https://en.wikipedia.org/wiki/SVG) - Scalable Vector Graphics (SVG) image
- [`swf`](https://en.wikipedia.org/wiki/SWF) - Adobe Flash (SWF) animation
- [`tar`](<https://en.wikipedia.org/wiki/Tar_(computing)#File_format>) - Tar archive
- [`tif`](https://en.wikipedia.org/wiki/Tagged_Image_File_Format) - Tagged Image File Format (TIFF) image ([image details](https://freewebptojpg.com/mime/image/tiff))
- [`ttc`](https://en.wikipedia.org/wiki/TrueType#TrueType_Collection) - Collection of TrueType fonts
- [`ttf`](https://en.wikipedia.org/wiki/TrueType) - TrueType font
- [`vcf`](https://en.wikipedia.org/wiki/VCard) - vCard contact
- [`voc`](https://wiki.multimedia.cx/index.php/Creative_Voice) - Creative Voice audio
- [`vsdx`](https://en.wikipedia.org/wiki/Microsoft_Visio#File_formats) - Microsoft Visio drawing, template or stencil without macros
- [`vtt`](https://en.wikipedia.org/wiki/WebVTT) - Web Video Text Tracks (WebVTT) subtitles
- [`wasm`](https://en.wikipedia.org/wiki/WebAssembly) - WebAssembly module
- [`wav`](https://en.wikipedia.org/wiki/WAV) - Waveform (WAV) audio, also in the forms RF64 and BW64 for files larger than 4 GB
- [`webm`](https://en.wikipedia.org/wiki/WebM) - WebM video
- [`webp`](https://en.wikipedia.org/wiki/WebP) - WebP image ([image details](https://freewebptojpg.com/mime/image/webp))
- [`wma`](https://en.wikipedia.org/wiki/Windows_Media_Audio) - Windows Media Audio (WMA), or other audio in an ASF file
- [`wmv`](https://en.wikipedia.org/wiki/Windows_Media_Video) - Windows Media Video (WMV), or other video in an ASF file
- [`woff`](https://en.wikipedia.org/wiki/Web_Open_Font_Format) - Web Open Font Format (WOFF) font
- [`woff2`](https://en.wikipedia.org/wiki/Web_Open_Font_Format) - Web Open Font Format 2 (WOFF2) font
- [`wv`](https://en.wikipedia.org/wiki/WavPack) - WavPack audio
- [`xcf`](<https://en.wikipedia.org/wiki/XCF_(file_format)>) - GIMP image ([image details](https://freewebptojpg.com/mime/image/xcf))
- [`xlsm`](https://en.wikipedia.org/wiki/Office_Open_XML) - Microsoft Excel workbook with macros
- [`xlsx`](https://en.wikipedia.org/wiki/Office_Open_XML) - Microsoft Excel workbook
- [`xltm`](https://en.wikipedia.org/wiki/Office_Open_XML) - Microsoft Excel template with macros
- [`xltx`](https://en.wikipedia.org/wiki/Office_Open_XML) - Microsoft Excel template
- [`xm`](https://wiki.openmpt.org/Manual:_Module_formats#The_FastTracker_2_format_.28.xm.29) - FastTracker 2 music module
- [`xml`](https://en.wikipedia.org/wiki/XML) - XML document
- [`xpi`](https://en.wikipedia.org/wiki/XPInstall) - Firefox add-on
- [`xz`](https://en.wikipedia.org/wiki/Xz) - File compressed with XZ
- [`Z`](https://fileinfo.com/extension/z) - File compressed with the Unix program `compress`
- [`zip`](<https://en.wikipedia.org/wiki/Zip_(file_format)>) - ZIP archive
- [`zst`](https://en.wikipedia.org/wiki/Zstandard) - File compressed with Zstandard

Pull requests for other common file types are welcome.

## Tests

To run the tests, use this command:

```bash
swift test
```

The example tests use the sample files in `Tests/Fixtures`. The property tests make many random inputs with [hegel-swift](https://github.com/velocityzen/hegel-swift). They run only on macOS and Linux.

The [benchmarks](Benchmarks/README.md) are in a separate package.

## Contributing

To add a file type:

1. Add a case to `FileTypeExtension`.
2. Add a definition to one of the lists in `Sources/FileType/Definitions`.
3. Add a sample file with the name `fixture.<extension>` to `Tests/Fixtures`.
4. Add the type to the list in this README.

CI runs `swift format` in strict mode. Before you push, format the code:

```bash
swift format --in-place --recursive Package.swift Sources Tests \
    Benchmarks/Package.swift Benchmarks/Benchmarks
```
