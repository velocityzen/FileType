# FileType

A Swift library that finds the type of a file from its content, not from its name. It knows more than 180 types.

FileType started as a Swift port of [file-type](https://github.com/sindresorhus/file-type). The API is on the [Swift Package Index](https://swiftpackageindex.com/velocityzen/FileType/documentation/filetype).

## Requirements

- Swift 6.4 or later
- macOS, iOS, tvOS, watchOS or visionOS 27 or later, or Linux

Version 2.2.1 supports older systems, from macOS 11 and iOS 14.

## Installation

Add the package to your `Package.swift`:

```swift
dependencies: [
    .package(url: "https://github.com/velocityzen/FileType", from: "3.0.0")
]
```

Then add `FileType` to the dependencies of your target.

On Linux, install the headers of zlib too. The official Swift images have them. On Debian and Ubuntu, the package is `zlib1g-dev`.

## Find the type of a file

`FileType.read(from:)` takes the URL of a file and returns a `Result`:

```swift
import FileType

let url = URL(filePath: "/path/to/some-file.jpg")

switch FileType.read(from: url) {
    case .success(let type?): print(type.ext, type.mime)  // jpg image/jpeg
    case .success(nil): print("The type is not known")
    case .failure(let error): print(error.localizedDescription)
}
```

It also takes a `FileHandle`. It always looks at the file from its start, and it does not change the offset of the handle.

If the bytes are in memory, use `detect(in:)`:

```swift
let type = FileType.detect(in: data)

type?.type == .jpg  // true
```

## Look for some types only

A MIME group is the first part of a MIME type, such as `image` in `image/jpeg`. If you know what you want, give the groups. The search is faster, and it never gives a type of another group:

```swift
let image = FileType.detect(in: data, matching: .image)
let media = FileType.read(from: url, matching: [.audio, .video])
```

## How much of a file it reads

FileType reads only the parts that decide about the type. So the size of a file does not change the memory that a detection takes.

| Files | What it reads |
| --- | --- |
| Most types | the first 4 KB |
| ZIP archives, and the types that are ZIP archives, such as DOCX, EPUB, Pages and JAR | the start, the list of entries at the end, and a small part of at most three entries |
| PDF | all of the file, in parts of 64 KB, because the text that identifies an Adobe Illustrator file can be anywhere |
| PNG, TIFF and asar | the start, and the headers that the start points to |
| ISO disc images, and files that the library does not know | the first 4 KB, and 6 bytes at 32 KB |

If you download a file or read it from another source, `dataRequirement(for:)` says how much to get first:

```swift
switch FileType.dataRequirement(for: .mkv) {
    case .prefix(let count): print("The first \(count) bytes are enough")
    case .fullFile: print("The bytes that decide can be anywhere")
}
```

An audio file can have an ID3 header with a cover image in front. The size of that header comes on top of a prefix.

## Damaged files

A damaged or hostile file gives a type or `nil`. It does not crash the app, and the numbers in the file cannot make a detection read without end. The property tests check this with damaged copies of each fixture.

## Uniform Type Identifiers

On Apple platforms, FileType also finds a type from a `UTType` or from its identifier:

```swift
import FileType
import UniformTypeIdentifiers

FileType.detect(utType: .png)?.ext  // "png"
FileType.detect(uti: "public.jpeg")?.ext  // "jpg"
```

## Functions

| Function | What it returns |
| --- | --- |
| `FileType.read(from:matching:)` | the type of the file at a URL or of an open `FileHandle`, as a `Result` |
| `FileType.detect(in:matching:)` | the type of the bytes in `Data` |
| `FileType.detect(uti:)`, `FileType.detect(utType:)` | the type for a Uniform Type Identifier, on Apple platforms |
| `FileType.all(for:)` | all types with an extension or in a MIME group |
| `FileType.dataRequirement(for:)` | the part of a file that the detection of a type or a group needs |
| `FileType.minimumPrefixBytes(for:)` | the number of bytes at the start of a file that can exclude a type or a group |
| `FileType.mimeGroup` | the MIME group of the type |
| `FileTypeExtension.canonicalFileExtension` | the usual file extension of the type |

The parameter `matching:` is optional.

## Change from version 2

- `detect(contentsOf:)` and `detect(using:)` are deprecated. Use `read(from:)`. The old functions throw the error that `read(from:)` returns.
- `getFor(data:)`, `getFor(type:)`, `getBytesCountFor(type:)` and `getBytesCountFor(types:)` are not there any more. Use `detect(in:)`, `all(for:)` and `minimumPrefixBytes(for:)`.
- A `FileHandle` keeps its offset. In version 2, a detection moved it.
- `dataRequirement(for:)` gives `.fullFile` for PNG, APNG, DNG, ARW and the group `image`. It gives a longer prefix for MKV, WebM, M3U, MPD and ISM. In version 2, the prefix was too short for some of these files.

## Supported file types

- [`3g2`](https://en.wikipedia.org/wiki/3GP_and_3G2#3G2) - Multimedia container format defined by the 3GPP2 for 3G CDMA2000 multimedia services
- [`3gp`](https://en.wikipedia.org/wiki/3GP_and_3G2#3GP) - Multimedia container format defined by the Third Generation Partnership Project (3GPP) for 3G UMTS multimedia services
- [`3mf`](https://en.wikipedia.org/wiki/3D_Manufacturing_Format) - 3D Manufacturing Format
- [`7z`](https://en.wikipedia.org/wiki/7z)
- [`aac`](https://en.wikipedia.org/wiki/Advanced_Audio_Coding) - Advanced Audio Coding
- [`ac3`](https://www.atsc.org/standard/a522012-digital-audio-compression-ac-3-e-ac-3-standard-12172012/) - ATSC A/52 Audio File
- [`ace`](https://en.wikipedia.org/wiki/ACE_(compressed_file_format))
- [`ai`](https://en.wikipedia.org/wiki/Adobe_Illustrator_Artwork) - Adobe Illustrator Artwork
- [`aif`](https://en.wikipedia.org/wiki/Audio_Interchange_File_Format)
- [`alias`](https://en.wikipedia.org/wiki/Alias_%28Mac_OS%29) - macOS Alias file
- [`amr`](https://en.wikipedia.org/wiki/Adaptive_Multi-Rate_audio_codec)
- [`ape`](https://en.wikipedia.org/wiki/Monkey%27s_Audio) - Monkey's Audio
- [`apk`](https://en.wikipedia.org/wiki/Apk_(file_format))
- [`apng`](https://en.wikipedia.org/wiki/APNG) — [image details](https://freewebptojpg.com/mime/image/apng) - Animated Portable Network Graphics
- [`ar`](<https://en.wikipedia.org/wiki/Ar_(Unix)>)
- [`arj`](https://en.wikipedia.org/wiki/ARJ)
- [`arrow`](https://arrow.apache.org) - Columnar format for tables of data
- [`arw`](https://en.wikipedia.org/wiki/Raw_image_format#ARW) — [image details](https://freewebptojpg.com/mime/image/sony-arw) - Sony Alpha Raw image file
- [`asar`](https://github.com/electron/asar) - Simple extensive tar-like archive format with indexing
- [`asf`](https://en.wikipedia.org/wiki/Advanced_Systems_Format) - Advanced Systems Format
- [`avi`](https://en.wikipedia.org/wiki/Audio_Video_Interleave)
- [`avif`](<https://en.wikipedia.org/wiki/AV1#AV1_Image_File_Format_(AVIF)>) — [image details](https://freewebptojpg.com/mime/image/avif) - AV1 Image File Format
- [`avro`](https://avro.apache.org)
- [`blend`](https://wiki.blender.org/index.php/Dev:Source/Architecture/File_Format)
- [`bmp`](https://en.wikipedia.org/wiki/BMP_file_format) — [image details](https://freewebptojpg.com/mime/image/bmp)
- [`bpg`](https://bellard.org/bpg/) — [image details](https://freewebptojpg.com/mime/image/bpg)
- [`bz2`](https://en.wikipedia.org/wiki/Bzip2)
- [`cab`](<https://en.wikipedia.org/wiki/Cabinet_(file_format)>)
- [`caf`](https://en.wikipedia.org/wiki/Core_Audio_Format) - Apple Core Audio Format
- [`cfb`](https://en.wikipedia.org/wiki/Compound_File_Binary_Format)
- [`chm`](https://en.wikipedia.org/wiki/Microsoft_Compiled_HTML_Help) - Microsoft Compiled HTML Help
- [`class`](https://en.wikipedia.org/wiki/Java_class_file) - Compiled Java class
- [`cpio`](https://en.wikipedia.org/wiki/Cpio)
- [`cr2`](https://fileinfo.com/extension/cr2) - Canon Raw image file (v2) — [image details](https://freewebptojpg.com/mime/image/canon-cr2)
- [`cr3`](https://fileinfo.com/extension/cr3) - Canon Raw image file (v3) — [image details](https://freewebptojpg.com/mime/image/canon-cr3)
- [`crx`](https://developer.chrome.com/extensions/crx)
- [`cur`](<https://en.wikipedia.org/wiki/ICO_(file_format)>) — [image details](https://freewebptojpg.com/mime/image/cur)
- [`dat`](https://en.wikipedia.org/wiki/Windows_Registry) - Windows Registry hive
- [`dcm`](https://en.wikipedia.org/wiki/DICOM#Data_format) — [image details](https://freewebptojpg.com/mime/image/dicom-rle) - DICOM Image File
- [`deb`](<https://en.wikipedia.org/wiki/Deb_(file_format)>)
- [`dff`](https://en.wikipedia.org/wiki/Direct_Stream_Digital) - Direct Stream Digital Interchange File Format (DSDIFF)
- [`dmg`](https://en.wikipedia.org/wiki/Apple_Disk_Image)
- [`dng`](https://en.wikipedia.org/wiki/Digital_Negative) — [image details](https://freewebptojpg.com/mime/image/dng) - Adobe Digital Negative image file
- [`docm`](https://en.wikipedia.org/wiki/Office_Open_XML)
- [`docx`](https://en.wikipedia.org/wiki/Office_Open_XML)
- [`dotm`](https://en.wikipedia.org/wiki/Office_Open_XML)
- [`dotx`](https://en.wikipedia.org/wiki/Office_Open_XML)
- [`drc`](https://google.github.io/draco/)
- [`dwg`](https://en.wikipedia.org/wiki/.dwg)
- [`dsf`](https://dsd-guide.com/sites/default/files/white-papers/DSFFileFormatSpec_E.pdf) - Sony DSD Stream File (DSF)
- [`elf`](https://en.wikipedia.org/wiki/Executable_and_Linkable_Format) - Unix Executable and Linkable Format
- [`eot`](https://en.wikipedia.org/wiki/Embedded_OpenType)
- [`eps`](https://en.wikipedia.org/wiki/Encapsulated_PostScript) - Encapsulated PostScript
- [`epub`](https://en.wikipedia.org/wiki/EPUB)
- [`exe`](https://en.wikipedia.org/wiki/.exe)
- [`f4a`](https://en.wikipedia.org/wiki/Flash_Video) - Audio-only ISO base media file format used by Adobe Flash Player
- [`f4b`](https://en.wikipedia.org/wiki/Flash_Video) - Audiobook and podcast ISO base media file format used by Adobe Flash Player
- [`f4p`](https://en.wikipedia.org/wiki/Flash_Video) - ISO base media file format protected by Adobe Access DRM used by Adobe Flash Player
- [`f4v`](https://en.wikipedia.org/wiki/Flash_Video) - ISO base media file format used by Adobe Flash Player
- [`fbx`](https://en.wikipedia.org/wiki/FBX)
- [`flac`](https://en.wikipedia.org/wiki/FLAC)
- [`flif`](https://en.wikipedia.org/wiki/Free_Lossless_Image_Format) — [image details](https://freewebptojpg.com/mime/image/flif)
- [`flv`](https://en.wikipedia.org/wiki/Flash_Video)
- [`gif`](https://en.wikipedia.org/wiki/GIF) — [image details](https://freewebptojpg.com/mime/image/gif)
- [`glb`](https://github.com/KhronosGroup/glTF) - GL Transmission Format
- [`gz`](https://en.wikipedia.org/wiki/Gzip)
- [`heic`](https://nokiatech.github.io/heif/technical.html) — [image details](https://freewebptojpg.com/mime/image/heic)
- [`icc`](https://en.wikipedia.org/wiki/ICC_profile)
- [`icns`](https://en.wikipedia.org/wiki/Apple_Icon_Image_format) — [image details](https://freewebptojpg.com/mime/image/apple-icns)
- [`ico`](<https://en.wikipedia.org/wiki/ICO_(file_format)>) — [image details](https://freewebptojpg.com/mime/image/ico)
- [`ics`](https://en.wikipedia.org/wiki/ICalendar#Data_format) - iCalendar
- [`ism`](https://learn.microsoft.com/en-us/previous-versions/iis/smooth-streaming-client/iis-smooth-streaming-client-manifest-smoothstreamingmedia-element) - Microsoft Smooth Streaming manifest
- [`iso`](https://en.wikipedia.org/wiki/ISO_9660) - Image of a disc (ISO 9660)
- [`indd`](https://en.wikipedia.org/wiki/Adobe_InDesign#File_format)
- [`it`](https://wiki.openmpt.org/Manual:_Module_formats#The_Impulse_Tracker_format_.28.it.29) - Audio module format: Impulse Tracker
- [`j2c`](https://en.wikipedia.org/wiki/JPEG_2000) — [image details](https://freewebptojpg.com/mime/image/j2c) - JPEG 2000 codestream
- [`jar`](https://en.wikipedia.org/wiki/JAR_(file_format))
- [`jp2`](https://en.wikipedia.org/wiki/JPEG_2000) — [image details](https://freewebptojpg.com/mime/image/jpeg-2000) - JPEG 2000
- [`jpg`](https://en.wikipedia.org/wiki/JPEG) — [image details](https://freewebptojpg.com/mime/image/jpeg)
- [`jls`](https://en.wikipedia.org/wiki/JPEG-LS) — [image details](https://freewebptojpg.com/mime/image/jpeg-ls)
- [`jmp`](https://www.jmp.com) - JMP data file
- [`jpm`](https://en.wikipedia.org/wiki/JPEG_2000) — [image details](https://freewebptojpg.com/mime/image/jpm) - JPEG 2000
- [`jpx`](https://en.wikipedia.org/wiki/JPEG_2000) — [image details](https://freewebptojpg.com/mime/image/jpx) - JPEG 2000
- [`jxl`](https://en.wikipedia.org/wiki/JPEG_XL) — [image details](https://freewebptojpg.com/mime/image/jxl) - JPEG XL image format
- [`jxr`](https://en.wikipedia.org/wiki/JPEG_XR) — [image details](https://freewebptojpg.com/mime/image/jxr)
- [`key`](<https://en.wikipedia.org/wiki/Keynote_(presentation_software)>) - Apple Keynote presentation
- [`ktx`](https://www.khronos.org/opengles/sdk/tools/KTX/file_format_spec/) — [image details](https://freewebptojpg.com/mime/image/ktx)
- [`lnk`](https://en.wikipedia.org/wiki/Shortcut_%28computing%29#Microsoft_Windows) - Microsoft Windows file shortcut
- [`lz`](https://en.wikipedia.org/wiki/Lzip)
- [`lz4`](https://en.wikipedia.org/wiki/LZ4_(compression_algorithm))
- [`lzh`](<https://en.wikipedia.org/wiki/LHA_(file_format)>) - LZH archive
- [`m3u`](https://en.wikipedia.org/wiki/M3U) - HLS playlist when HLS-specific `#EXT-X-` tags are present
- [`m4a`](https://en.wikipedia.org/wiki/M4A) - Audio-only MPEG-4 files
- [`m4b`](https://en.wikipedia.org/wiki/M4B) - Audiobook and podcast MPEG-4 files, which also contain metadata including chapter markers, images, and hyperlinks
- [`m4p`](https://en.wikipedia.org/wiki/MPEG-4_Part_14#Filename_extensions) - MPEG-4 files with audio streams encrypted by FairPlay Digital Rights Management as were sold through the iTunes Store
- [`m4v`](https://en.wikipedia.org/wiki/M4V) - MPEG-4 Visual bitstreams
- [`macho`](https://en.wikipedia.org/wiki/Mach-O)
- [`mid`](https://en.wikipedia.org/wiki/MIDI)
- [`mie`](https://en.wikipedia.org/wiki/Sidecar_file) - Dedicated meta information format which supports storage of binary as well as textual meta information
- [`mj2`](https://en.wikipedia.org/wiki/Motion_JPEG_2000) - Motion JPEG 2000
- [`mkv`](https://en.wikipedia.org/wiki/Matroska)
- [`mobi`](https://en.wikipedia.org/wiki/Mobipocket) - Mobipocket
- [`mov`](https://en.wikipedia.org/wiki/QuickTime_File_Format)
- [`mp1`](https://en.wikipedia.org/wiki/MPEG-1_Audio_Layer_I) - MPEG-1 Audio Layer I
- [`mp2`](https://en.wikipedia.org/wiki/MPEG-1_Audio_Layer_II)
- [`mp3`](https://en.wikipedia.org/wiki/MP3)
- [`mp4`](https://en.wikipedia.org/wiki/MPEG-4_Part_14#Filename_extensions)
- [`mpd`](https://en.wikipedia.org/wiki/Dynamic_Adaptive_Streaming_over_HTTP) - MPEG-DASH manifest
- [`mpc`](https://en.wikipedia.org/wiki/Musepack) - Musepack (SV7 & SV8)
- [`mpg`](https://en.wikipedia.org/wiki/MPEG-1)
- [`mts`](https://en.wikipedia.org/wiki/.m2ts) - MPEG-2 Transport Stream, both raw and Blu-ray Disc Audio-Video (BDAV) versions
- [`mxf`](https://en.wikipedia.org/wiki/Material_Exchange_Format)
- [`nef`](https://www.nikonusa.com/en/learn-and-explore/a/products-and-innovation/nikon-electronic-format-nef.html) — [image details](https://freewebptojpg.com/mime/image/nikon-nef) - Nikon Electronic Format image file
- [`nes`](https://fileinfo.com/extension/nes)
- [`numbers`](<https://en.wikipedia.org/wiki/Numbers_(spreadsheet)>) - Apple Numbers spreadsheet
- [`odg`](https://en.wikipedia.org/wiki/OpenDocument) - OpenDocument graphics
- [`odp`](https://en.wikipedia.org/wiki/OpenDocument) - OpenDocument for presentations
- [`ods`](https://en.wikipedia.org/wiki/OpenDocument) - OpenDocument for spreadsheets
- [`odt`](https://en.wikipedia.org/wiki/OpenDocument) - OpenDocument for word processing
- [`oga`](https://en.wikipedia.org/wiki/Ogg)
- [`ogg`](https://en.wikipedia.org/wiki/Ogg)
- [`ogm`](https://en.wikipedia.org/wiki/Ogg)
- [`ogv`](https://en.wikipedia.org/wiki/Ogg)
- [`ogx`](https://en.wikipedia.org/wiki/Ogg)
- [`opus`](<https://en.wikipedia.org/wiki/Opus_(audio_format)>)
- [`orf`](https://en.wikipedia.org/wiki/ORF_format) — [image details](https://freewebptojpg.com/mime/image/olympus-orf) - Olympus Raw image file
- [`otf`](https://en.wikipedia.org/wiki/OpenType)
- [`otg`](https://en.wikipedia.org/wiki/OpenDocument) - OpenDocument graphics template
- [`otp`](https://en.wikipedia.org/wiki/OpenDocument) - OpenDocument presentation template
- [`ots`](https://en.wikipedia.org/wiki/OpenDocument) - OpenDocument spreadsheet template
- [`ott`](https://en.wikipedia.org/wiki/OpenDocument) - OpenDocument text template
- [`pages`](<https://en.wikipedia.org/wiki/Pages_(word_processor)>) - Apple Pages document
- [`parquet`](https://parquet.apache.org)
- [`pcap`](https://wiki.wireshark.org/Development/LibpcapFileFormat) - Libpcap File Format
- [`pdf`](https://en.wikipedia.org/wiki/Portable_Document_Format)
- [`pgp`](https://en.wikipedia.org/wiki/Pretty_Good_Privacy) - Pretty Good Privacy
- [`png`](https://en.wikipedia.org/wiki/Portable_Network_Graphics) — [image details](https://freewebptojpg.com/mime/image/png)
- [`ppsm`](https://en.wikipedia.org/wiki/Office_Open_XML)
- [`ppsx`](https://en.wikipedia.org/wiki/Office_Open_XML)
- [`potm`](https://en.wikipedia.org/wiki/Office_Open_XML)
- [`potx`](https://en.wikipedia.org/wiki/Office_Open_XML)
- [`pptm`](https://en.wikipedia.org/wiki/Office_Open_XML)
- [`pptx`](https://en.wikipedia.org/wiki/Office_Open_XML)
- [`ps`](https://en.wikipedia.org/wiki/Postscript)
- [`psd`](https://en.wikipedia.org/wiki/Adobe_Photoshop#File_format) — [image details](https://freewebptojpg.com/mime/image/psd)
- [`pst`](https://en.wikipedia.org/wiki/Personal_Storage_Table)
- [`qcp`](https://en.wikipedia.org/wiki/QCP)
- [`raf`](https://en.wikipedia.org/wiki/Raw_image_format) — [image details](https://freewebptojpg.com/mime/image/fuji-raf) - Fujifilm RAW image file
- [`rar`](<https://en.wikipedia.org/wiki/RAR_(file_format)>)
- [`reg`](https://en.wikipedia.org/wiki/Windows_Registry) - Windows Registry export
- [`rm`](https://en.wikipedia.org/wiki/RealMedia)
- [`rpm`](https://fileinfo.com/extension/rpm)
- [`rtf`](https://en.wikipedia.org/wiki/Rich_Text_Format)
- [`rw2`](https://en.wikipedia.org/wiki/Raw_image_format) — [image details](https://freewebptojpg.com/mime/image/Panasonic-raw-(rw2)) - Panasonic RAW image file
- [`s3m`](https://wiki.openmpt.org/Manual:_Module_formats#The_ScreamTracker_3_format_.28.s3m.29) - Audio module format: ScreamTracker 3
- [`sav`](https://en.wikipedia.org/wiki/IBM_SPSS_Statistics) - SPSS data file
- [`shp`](https://en.wikipedia.org/wiki/Shapefile) - Geospatial vector data format
- [`skp`](https://en.wikipedia.org/wiki/SketchUp) - SketchUp
- [`spx`](https://en.wikipedia.org/wiki/Ogg)
- [`sqlite`](https://www.sqlite.org/fileformat2.html)
- [`stl`](<https://en.wikipedia.org/wiki/STL_(file_format)>) - Standard Tesselated Geometry File Format (ASCII only)
- [`swf`](https://en.wikipedia.org/wiki/SWF)
- [`tar`](<https://en.wikipedia.org/wiki/Tar_(computing)#File_format>)
- [`tif`](https://en.wikipedia.org/wiki/Tagged_Image_File_Format) — [image details](https://freewebptojpg.com/mime/image/tiff)
- [`ttc`](https://en.wikipedia.org/wiki/TrueType#TrueType_Collection) - TrueType Collection
- [`ttf`](https://en.wikipedia.org/wiki/TrueType)
- [`vcf`](https://en.wikipedia.org/wiki/VCard) - vCard
- [`voc`](https://wiki.multimedia.cx/index.php/Creative_Voice) - Creative Voice File
- [`vsdx`](https://en.wikipedia.org/wiki/Microsoft_Visio#File_formats)
- [`vtt`](https://en.wikipedia.org/wiki/WebVTT)
- [`wasm`](https://en.wikipedia.org/wiki/WebAssembly)
- [`wav`](https://en.wikipedia.org/wiki/WAV)
- [`webm`](https://en.wikipedia.org/wiki/WebM)
- [`webp`](https://en.wikipedia.org/wiki/WebP) — [image details](https://freewebptojpg.com/mime/image/webp)
- [`woff2`](https://en.wikipedia.org/wiki/Web_Open_Font_Format)
- [`woff`](https://en.wikipedia.org/wiki/Web_Open_Font_Format)
- [`wv`](https://en.wikipedia.org/wiki/WavPack) - WavPack
- [`xcf`](<https://en.wikipedia.org/wiki/XCF_(file_format)>) — [image details](https://freewebptojpg.com/mime/image/xcf) - eXperimental Computing Facility
- [`xlsm`](https://en.wikipedia.org/wiki/Office_Open_XML)
- [`xlsx`](https://en.wikipedia.org/wiki/Office_Open_XML)
- [`xltm`](https://en.wikipedia.org/wiki/Office_Open_XML)
- [`xltx`](https://en.wikipedia.org/wiki/Office_Open_XML)
- [`xm`](https://wiki.openmpt.org/Manual:_Module_formats#The_FastTracker_2_format_.28.xm.29) - Audio module format: FastTracker 2
- [`xml`](https://en.wikipedia.org/wiki/XML)
- [`xpi`](https://en.wikipedia.org/wiki/XPInstall)
- [`xz`](https://en.wikipedia.org/wiki/Xz)
- [`Z`](https://fileinfo.com/extension/z)
- [`zip`](<https://en.wikipedia.org/wiki/Zip_(file_format)>)
- [`zst`](https://en.wikipedia.org/wiki/Zstandard) - Archive file

_Pull requests are welcome for additional commonly used file types._

## Tests

Install Swift 6.4 or later, and run:

```bash
swift test
```

This runs example tests with the files in `Tests/Fixtures`, and property tests that use [hegel-swift](https://github.com/velocityzen/hegel-swift). The property tests run on macOS and Linux only.

The [benchmarks](Benchmarks/README.md) are in a package of their own.

CI runs `swift format` in strict mode. Before you push, format the code:

```bash
swift format --in-place --recursive Package.swift Sources Tests \
    Benchmarks/Package.swift Benchmarks/Benchmarks
```
