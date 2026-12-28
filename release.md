# FileType 3.1.0

*Changes since 3.0.0*

This version knows five more file types, and it can tell you which types a file extension can mean. It also corrects the type of many files. No function is gone, but some files now have another type. If your code compares types, read the next section.

## Changed Results

| Files | Version 3.0.0 | Version 3.1.0 |
| --- | --- | --- |
| Windows Media audio | `asf` | `wma` |
| Windows Media video | `asf` | `wmv` |
| Matroska files with audio and without video | `mkv` | `mka` |
| SVG images | `xml` or `nil` | `svg` |
| Raw images from Pentax cameras | `tif` | `pef` |
| Protected music from the iTunes Store (`m4p`) | MIME type `video/mp4` | MIME type `audio/mp4` |

- If your code looks for `asf`, also look for `wma` and `wmv`. An ASF file without a known audio or video stream still has the type `asf`.
- If your code looks for audio in files of the type `mkv`, look for `mka`.
- If your code looks for the group `video`, it does not find `m4p` files any more. They are now in the group `audio`.
- If your code looks for the group `image`, it now also finds SVG images. An SVG image is a text file, and the image functions of the system cannot read it.
- `localizedDescription` of a `FileTypeReadError` is now a full sentence, such as "The file could not be read: permission denied." The property `description` stays the same.

If you use `dataRequirement(for:)` to stop a download early, some types now need more of the file:

- ASF, MKV, NEF, bzip2, XZ and the groups `audio` and `video` now need the full file. The new types WMA, WMV, MKA and PEF also need it.
- MP3 needs the first 4,096 bytes after its ID3 header.
- MP4, HEIC and AVIF need the first 256 bytes.
- SVG needs the first 16 KB.
- SWF needs the first 14 bytes. ICO and CUR need the first 6 bytes.

`minimumPrefixBytes(for:)` also has new values. For the group `image`, the result is now 16,384.

## New Features

FileType detects five new types:

| Type | Extension | MIME type |
| --- | --- | --- |
| Matroska audio | `mka` | `audio/x-matroska` |
| Raw image from a Pentax camera | `pef` | `image/x-pentax-pef` |
| SVG image | `svg` | `image/svg+xml` |
| Windows Media audio | `wma` | `audio/x-ms-wma` |
| Windows Media video | `wmv` | `video/x-ms-wmv` |

You can now find the types that a file extension can mean. This works on all systems, and it does not read a file:

```swift
FileType.all(forFileExtension: "jpeg").map(\.type)  // [.jpg]
FileTypeExtension.jpg.fileExtensions  // ["jpg", "jpeg", "jpe", "jfif"]
```

One extension can have several types. For example, `ogg` can mean `ogg`, `oga`, `opus` or `spx`.

## Improvements

- A search in several MIME groups is much faster. A search for images, audio and video in memory takes less than 1 µs. Before, it took 26 µs.
- The package is smaller to check out. The test samples now have 31 MB, not 105 MB.

## Fixes

Crashes:

- If you pass a closed `FileHandle` to `FileType.read(from:)`, the result is now a failure with the code `EBADF`. Before, the process stopped.

Files that had no type, or a type that was too general:

- Apple disk images with any compression, or without compression, are now `dmg`. Before, only some images with zlib compression had this type. The others were `bz2`, `xz` or `nil`.
- WAV files of more than 4 GB, which start with `RF64` or `BW64`, are now `wav`.
- ORF images from more Olympus cameras, and NEF images from more Nikon cameras, now have their type.
- A big-endian DNG is now `dng`. Before, it was `tif`.
- Visio templates and stencils are now `vsdx`. Before, they were `zip`.
- Office files and 3MF models that use single quotes in their list of content types now have their type. Before, they were `zip`.
- Fonts for Apple systems with the version `true` are now `ttf`, and Flash files with LZMA compression are now `swf`.
- PCAP files with times in nanoseconds are now `pcap`, and BigTIFF images are now `tif`.
- A QuickTime file that starts with a `skip` box is now `mov`.
- An MP3 file with extra bytes after its ID3 header is now `mp3`. A file on disk that ends inside its ID3 header is also `mp3`.
- A PNG with a damaged chunk before its pixels is now `png`.

Files that had a wrong type:

- Resource files of the classic Mac OS (`.rsrc` and `.dfont`) are no longer `ico`.
- A TIFF image with a tag for printers is `arw` only if it comes from a Sony camera.
- A HEIF or AVIF image with a less common brand is no longer `mp4`.
- An MPD manifest with a long document type declaration is no longer `xml`.

# FileType 3.0.0

*Changes since 2.2.1*

Version 3 reads only the parts of a file that identify its type. It is faster, it uses much less memory, and it knows seven more file types. It needs macOS 27 and Swift 6.4.

## Breaking Changes

- The package needs Swift 6.4 and version 27 of macOS, iOS, tvOS, watchOS or visionOS. Linux still works. If you need an older system, stay on version 2.2.1.
- The library now depends on the packages [Bytes](https://github.com/velocityzen/Bytes), [fp-swift](https://github.com/velocityzen/fp-swift) and [fp-swift-bracket](https://github.com/velocityzen/fp-swift-bracket).
- The functions `getFor(data:)`, `getFor(type:)`, `getBytesCountFor(type:)` and `getBytesCountFor(types:)` are gone. They were deprecated in version 2.
- `FileTypeExtension` has seven new cases, and a later version can add more. A `switch` over `FileTypeExtension` or `FileTypeMIMEGroup` now needs a `default` or an `@unknown default` case.
- `detect(contentsOf:)` and `detect(using:)` now throw a `FileTypeReadError`. In version 2, they threw the errors of Foundation.
- `dataRequirement(for:)` and `minimumPrefixBytes(for:)` return new values for many types. In version 2, the prefix was too short for some files, or it gave a type that was too general.
- Some types need more bytes than before. For example, the first two bytes are no longer enough for BMP and EXE, and a DMG needs the full file.
- If the type of a file is not in the MIME groups that you pass, a search now always returns `nil`. In version 2, a search for videos returned `mp4` for a HEIC image.

## Migrate from Version 2

| Version 2 | Version 3 |
| --- | --- |
| `try FileType.detect(contentsOf: url)` | `FileType.read(from: url)` |
| `try FileType.detect(using: fileHandle)` | `FileType.read(from: fileHandle)` |
| `FileType.getFor(data: data)` | `FileType.detect(in: data)` |
| `FileType.getFor(type: .png)` | `FileType.all(for: .png)` |
| `FileType.getBytesCountFor(type: .png)` | `FileType.minimumPrefixBytes(for: .png)` |

The functions `detect(contentsOf:)` and `detect(using:)` still work, but they are deprecated.

If you have a `switch` over all file types or all MIME groups, add this case. Your code then still compiles when a later version adds a type:

```swift
@unknown default: print("A new file type")
```

If you use `dataRequirement(for:)` to stop a download early, look at your code again:

- PNG, APNG, DNG, ARW, TIFF, PDF, ZIP, DMG and the group `image` now need the full file.
- M3U, MPD, ISM, XML, REG, SKP and the group `video` need the first 16 KB.
- MKV and WebM need the first 4 KB.
- Many other types, such as MP4, JPEG, GIF, BMP and EXE, need a few more bytes than before. The longest of these prefixes has 389 bytes.

If your code has its own numbers for these prefixes, replace them with a call to `dataRequirement(for:)`.

## New Features

FileType detects seven new types:

| Type | Extension | MIME type |
| --- | --- | --- |
| Apple Keynote presentation | `key` | `application/vnd.apple.keynote` |
| Apple Numbers spreadsheet | `numbers` | `application/vnd.apple.numbers` |
| Apple Pages document | `pages` | `application/vnd.apple.pages` |
| Apple Core Audio file | `caf` | `audio/x-caf` |
| DSDIFF audio | `dff` | `audio/x-dff` |
| Compiled Java class | `class` | `application/java-vm` |
| ISO 9660 disc image | `iso` | `application/x-iso9660-image` |

The new function `FileType.read(from:)` takes a URL or a `FileHandle`, and optional MIME groups. It returns a `Result`, and an error tells you why the system cannot read the file:

```swift
switch FileType.read(from: url) {
    case .success(let fileType): print(fileType?.mime ?? "unknown")
    case .failure(let error) where error.code == .ENOENT: print("There is no such file")
    case .failure(let error): print(error.localizedDescription)
}
```

The error is a `FileTypeReadError`. It has the reason in words, and the error code of the system if there is one.

## Improvements

- A large file does not take more memory than a small one. For a ZIP archive of 128 MB, version 2.2.1 used 270 MB of memory. Version 3 uses 2 MB.
- Detection in memory is 8 to 140 times as fast for our JPEG, PNG, PDF, MP3, MP4, XML and ZIP samples. For the same files on disk, it is 1.5 to 8 times as fast. For a DOCX, both are about 1.2 times as fast. We measured this on a Mac with an M4 Max.
- Detection does not change the offset of a `FileHandle`. You can continue to read where you were.
- Each public function, type and property now has documentation. The README is new, and it explains how much of a file the library reads.

## Fixes

Crashes:

- A slice of `Data` that does not start at index 0 no longer stops the app.
- An ASF file with a false object size no longer stops the app.

Files that had no type, or a type that was too general:

- On disk, AAC and FLAC files with a large ID3 header now have the correct type. The same is true for a PNG with a large text block. Before, the result was `nil`.
- A JAR, APK, EPUB or PPTX with more than 2,048 entries now keeps its type. Before, it was `zip`.
- The two newer variants of cpio archives are now `cpio`.
- An audio file with several ID3 headers, or with an ID3 footer, now has the correct type. Before, the result was `nil`.
- On Apple platforms, `detect(utType:)` and `detect(uti:)` now know the system types of MPEG-2 transport streams, LZH archives and SQLite databases. Before, the result was `nil`.

Files that had a wrong type:

- Only AIFF audio is now `aif`. Before, each file that starts with `FORM` was `aif`, also images and texts.
- A UTF-16 text with a byte order mark is no longer `mp1`.
- Data that only looks like an MPEG audio header is no longer `mp1`, `mp2` or `mp3`.
- Text or an image inside an ID3 header no longer decides the type of the file.
- A tar archive is now `tar`, also if the name of its first file looks like another type. Before, an archive that started with the folder `BMP` was `bmp`. Only very old archives, which have no tar signature, can still have a wrong type.
- Some texts no longer have the type of an image, a program or a video. Before, "BMW sells more cars" was `bmp`, and "The free encyclopedia" was `mov`.
- Data in the zlib format is no longer `dmg`. Before, the first two bytes decided this.
- `detect(utType: .mpeg4Audio)` now gives `m4a`. Before, it gave `f4a`.
