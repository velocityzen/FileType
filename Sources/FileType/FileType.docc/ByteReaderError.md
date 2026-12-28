# ``ByteReaderError``

An error that tells you why the system cannot read a file.

## Overview

``FileType/read(from:matching:)-(URL,_)`` returns only one case of this error, ``unreadable(_:code:)``. Its first value is the reason in words, and `code` is the error code of the system, if there is one:

```swift
switch FileType.read(from: url) {
    case .success(let fileType): print(fileType?.mime ?? "unknown")
    case .failure(.unreadable(_, code: .ENOENT)): print("There is no such file")
    case .failure(let error): print(error.localizedDescription)
}
```

Damage in a file is not an error. If the library cannot recognize the content, the type is `nil`. For this reason, FileType never returns the cases ``damaged`` and ``readLimitExceeded``.

The [Bytes](https://github.com/velocityzen/Bytes) package defines this type. FileType exports it, so you do not need to import Bytes.

## Topics

### Reasons

- ``unreadable(_:code:)``
- ``damaged``
- ``readLimitExceeded``
