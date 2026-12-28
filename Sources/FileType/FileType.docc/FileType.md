# ``FileType``

Detect the type of a file from its content.

## Overview

The name of a file does not always tell you what is in it. The extension can be missing or wrong. FileType looks at the bytes of the file, and it knows more than 180 types, such as images, audio, video, documents and archives.

### Detect the type of a file

To detect the type of a file on disk, call ``FileType/read(from:matching:)-(URL,_)``:

```swift
import FileType

switch FileType.read(from: url) {
    case .success(let fileType?): print(fileType.ext, fileType.mime)  // jpg image/jpeg
    case .success(nil): print("The type is not known")
    case .failure(let error): print(error.localizedDescription)
}
```

If the bytes are already in memory, call ``FileType/detect(in:)``:

```swift
let fileType = FileType.detect(in: data)
```

The library reads only the parts of a file that identify its type. Because of this, a large file does not take more memory than a small one.

### Limit the search to some types

If you know what you are looking for, pass one or more MIME groups. A MIME group is the first part of a MIME type, such as `image` in `image/jpeg`. The result is then `nil` if the type of the file is not in these groups. For such a file, the search is usually faster:

```swift
let image = FileType.detect(in: data, matching: .image)
let media = FileType.read(from: url, matching: [.audio, .video])
```

### Detect a type during a download

You often want to know the type of a file before its download ends. ``FileType/dataRequirement(for:)-(FileTypeExtension)`` tells you how many bytes you need:

```swift
switch FileType.dataRequirement(for: .webm) {
    case .prefix(let count): print("Download \(count) bytes")
    case .fullFile: print("Download the whole file")
}
```

### Read damaged files

If a file is damaged, the result is a type or `nil`. A damaged or hostile file cannot crash your app, and it cannot keep the library busy without end. You get a ``FileTypeReadError`` only if the system cannot read the file.

## Topics

### Essentials

- ``FileType``
- ``FileTypeExtension``

### Detecting the type of a file

- ``FileType/read(from:matching:)-(URL,_)``
- ``FileType/read(from:matching:)-(FileHandle,_)``
- ``FileType/read(from:matching:)-(ByteReader,_)``
- ``FileTypeReadError``

### Detecting the type of data

- ``FileType/detect(in:)``
- ``FileType/detect(in:matching:)-(_,FileTypeMIMEGroup)``
- ``FileType/detect(in:matching:)-(_,[FileTypeMIMEGroup])``

### Inspecting a file type

- ``FileType/type``
- ``FileType/ext``
- ``FileType/mime``
- ``FileType/mimeGroup``
- ``FileTypeExtension/canonicalFileExtension``
- ``FileTypeExtension/fileExtensions``

### Listing the supported types

- ``FileType/all(for:)-(FileTypeExtension)``
- ``FileType/all(for:)-(FileTypeMIMEGroup)``
- ``FileTypeMIMEGroup``

### Looking up a file extension

- ``FileType/all(forFileExtension:)``

### Looking up a uniform type identifier

- ``FileType/detect(uti:)``
- ``FileType/detect(utType:)``

### Finding out how many bytes you need

- ``FileTypeDataRequirement``
- ``FileType/dataRequirement(for:)-(FileTypeExtension)``
- ``FileType/dataRequirement(for:)-([FileTypeExtension])``
- ``FileType/dataRequirement(for:)-(FileTypeMIMEGroup)``
- ``FileType/dataRequirement(for:)-([FileTypeMIMEGroup])``
- ``FileType/minimumPrefixBytes(for:)-(FileTypeExtension)``
- ``FileType/minimumPrefixBytes(for:)-([FileTypeExtension])``
- ``FileType/minimumPrefixBytes(for:)-(FileTypeMIMEGroup)``
- ``FileType/minimumPrefixBytes(for:)-([FileTypeMIMEGroup])``

### Deprecated

- ``FileType/detect(contentsOf:)``
- ``FileType/detect(contentsOf:matching:)-(_,FileTypeMIMEGroup)``
- ``FileType/detect(contentsOf:matching:)-(_,[FileTypeMIMEGroup])``
- ``FileType/detect(using:)``
- ``FileType/detect(using:matching:)-(_,FileTypeMIMEGroup)``
- ``FileType/detect(using:matching:)-(_,[FileTypeMIMEGroup])``
