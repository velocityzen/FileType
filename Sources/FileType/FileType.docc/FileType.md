# ``FileType``

Finds the type of a file from its content.

## Overview

``FileType/read(from:matching:)-(URL,_)`` returns the type of the file at a URL, and ``FileType/detect(in:)`` returns the type of bytes in memory. The result has the extension, the MIME type and the MIME group. It is `nil` if the library does not know the type.

A detection reads only the parts of a file that decide about its type. Most types need the first 4 KB. A ZIP archive also needs its end, and a PDF is searched to its end. So a large file does not take more memory than a small one.

A MIME group is the first part of a MIME type, such as `image`. If you know what you want, give one or more groups. The search is faster then, and it never gives a type of another group.

On Apple platforms, the library also finds a type from a `UTType` or from its identifier.

## Topics

### Core Types

- ``FileType``
- ``FileTypeExtension``
- ``FileTypeMIMEGroup``
- ``FileTypeDataRequirement``

### Detected File Metadata

- ``FileType/type``
- ``FileType/ext``
- ``FileType/mime``
- ``FileType/mimeGroup``
- ``FileTypeExtension/canonicalFileExtension``

### Detection

- ``FileType/read(from:matching:)-(URL,_)``
- ``FileType/read(from:matching:)-(FileHandle,_)``
- ``FileType/detect(in:)``
- ``FileType/detect(in:matching:)-(_,FileTypeMIMEGroup)``
- ``FileType/detect(in:matching:)-(_,[FileTypeMIMEGroup])``

### UTI Detection (Apple Platforms)

- ``FileType/detect(uti:)``
- ``FileType/detect(utType:)``

### Metadata And Planning

- ``FileType/all(for:)-(FileTypeExtension)``
- ``FileType/all(for:)-(FileTypeMIMEGroup)``
- ``FileType/minimumPrefixBytes(for:)-(FileTypeExtension)``
- ``FileType/minimumPrefixBytes(for:)-([FileTypeExtension])``
- ``FileType/minimumPrefixBytes(for:)-(FileTypeMIMEGroup)``
- ``FileType/minimumPrefixBytes(for:)-([FileTypeMIMEGroup])``
- ``FileType/dataRequirement(for:)-(FileTypeExtension)``
- ``FileType/dataRequirement(for:)-([FileTypeExtension])``
- ``FileType/dataRequirement(for:)-(FileTypeMIMEGroup)``
- ``FileType/dataRequirement(for:)-([FileTypeMIMEGroup])``

### Deprecated Functions

- ``FileType/detect(contentsOf:)``
- ``FileType/detect(contentsOf:matching:)-(_,FileTypeMIMEGroup)``
- ``FileType/detect(contentsOf:matching:)-(_,[FileTypeMIMEGroup])``
- ``FileType/detect(using:)``
- ``FileType/detect(using:matching:)-(_,FileTypeMIMEGroup)``
- ``FileType/detect(using:matching:)-(_,[FileTypeMIMEGroup])``
