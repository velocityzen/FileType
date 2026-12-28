import Bytes
import Foundation

/// A TIFF file, which can be a raw image from a camera.
///
/// The first directory of the file contains tags, which describe the image. A few of these tags
/// show which raw format it is. The directory can be anywhere in the file, even after the pixels.
enum TIFF: FileFormat, CaseIterable {
    /// A raw image in the format DNG, which can come from a camera of any company.
    case dng
    case sonyRaw
    case nikonRaw
    case pentaxRaw

    /// The signature of a TIFF file with little-endian numbers.
    static let littleEndian: Signature = [0x49, 0x49, 0x2A, 0x00]
    static let signature: Signature = .any([littleEndian, [0x4D, 0x4D, 0x00, 0x2A]])
    static let reads = FileTypeDataRequirement.fullFile

    /// Returns the raw format of an image.
    ///
    /// - Parameter file: The file to read.
    /// - Returns: The kind, or `nil` if the tags do not show a raw format.
    static func kinds(in file: ByteSection) -> Result<TIFF?, ByteReaderError> {
        // The file starts with "II" if its numbers are little-endian, and with "MM" if not
        file.integer(UInt8.self, at: 0, order: .bigEndian).flatMap { letter in
            TIFFFile(bytes: file, order: letter == UInt8(ascii: "M") ? .bigEndian : .littleEndian)
                .rawFormat()
        }
    }
}

/// The number of tags to read at most. Files from cameras have fewer than 100.
private let maximumTagCount = 512
/// The number of directories to read at most inside the first one. Files from cameras have up to 4.
private let maximumSubdirectoryCount = 8
/// The size of one tag in a directory, in bytes.
private let tagSize = 12
/// The size of an offset in the file, in bytes.
private let offsetSize = 4

/// The tags that show the format of a raw image.
private enum TIFFTag: UInt16 {
    case compression = 259
    case photometricInterpretation = 262
    /// The name of the company that made the camera.
    case make = 271
    /// The offsets of more directories. Each one describes another form of the image.
    case subdirectories = 330
    /// A tag for printers, which Sony cameras and some others write.
    case printImageMatching = 50_341
    case dngVersion = 50_706
}

/// The values of the tag PhotometricInterpretation for an image that is not developed.
private enum RawPixels {
    /// The data of the sensor, with one color for each pixel.
    static let sensorData: UInt16 = 32_803
    /// The data of the sensor, with all colors for each pixel. Cameras without colors also use it.
    static let linear: UInt16 = 34_892
}

/// The value of a tag.
private struct TIFFValue {
    /// The number of integers or characters in the value.
    let count: Int
    /// The offset in the file of the four bytes for the value. If the value is longer, these bytes
    /// contain its offset.
    let place: Int
    /// The first two of these bytes, as an integer.
    let short: UInt16
}

/// A TIFF file, with the order of the bytes in its numbers.
private struct TIFFFile {
    let bytes: ByteSection
    let order: ByteOrder

    /// Returns the raw format of the image, or `nil` if the tags do not show one.
    func rawFormat() -> Result<TIFF?, ByteReaderError> {
        directory(at: offset(in: bytes, at: 4)).flatMap { tags in
            // A DNG can come from a camera of any company, so this tag is more important than the
            // others
            if tags[.dngVersion] != nil {
                return .success(.dng)
            }
            return [sonyFormat(of:), pentaxFormat(of:), nikonFormat(of:)].firstValue { $0(tags) }
        }
    }

    /// Returns the format of a raw image from a Sony camera, or `nil` if the image is not one.
    ///
    /// Cameras of other companies also write the tag for printers, for example in a TIFF image. The
    /// raw images from Sony cameras are always little-endian.
    private func sonyFormat(
        of tags: [TIFFTag: TIFFValue]
    ) -> Result<TIFF?, ByteReaderError> {
        guard let make = tags[.make], tags[.printImageMatching] != nil, order == .littleEndian
        else {
            return .success(nil)
        }
        return hasText("SONY", in: make).map { $0 ? .sonyRaw : nil }
    }

    /// Returns the format of a raw image from a Pentax camera, or `nil` if the image is not one.
    ///
    /// The first directory describes the data of the sensor. In the raw formats of other companies,
    /// it describes a preview. A TIFF image that a program makes from the raw image keeps the name
    /// of the company, but it has other pixels.
    private func pentaxFormat(
        of tags: [TIFFTag: TIFFValue]
    ) -> Result<TIFF?, ByteReaderError> {
        guard let make = tags[.make], let pixels = tags[.photometricInterpretation]?.short,
            pixels == RawPixels.sensorData || pixels == RawPixels.linear
        else {
            return .success(nil)
        }
        // Ricoh bought Pentax, and Samsung sold some Pentax cameras under its own name
        return ["PENTAX", "RICOH", "SAMSUNG TECHWIN"].firstValue { name in
            hasText(name, in: make).map { $0 ? .pentaxRaw : nil }
        }
    }

    /// Returns the format of a raw image from a Nikon camera, or `nil` if the image is not one.
    ///
    /// A TIFF image from Nikon software also has the name of the company. But only a raw image has a
    /// directory for the data of the sensor.
    private func nikonFormat(
        of tags: [TIFFTag: TIFFValue]
    ) -> Result<TIFF?, ByteReaderError> {
        let jpeg: UInt16 = 6
        // The first image in a NEF is not compressed. It is a JPEG in the similar format NRW, which
        // this library does not know.
        guard let make = tags[.make], let subdirectories = tags[.subdirectories],
            tags[.compression]?.short != jpeg
        else {
            return .success(nil)
        }
        return hasText("NIKON", in: make).flatMap { isNikon in
            guard isNikon else {
                return .success(nil)
            }
            return offsets(in: subdirectories).flatMap { offsets in
                stride(from: 0, to: offsets.size, by: offsetSize).firstValue { place in
                    directory(at: offset(in: offsets, at: place)).map { tags in
                        tags[.photometricInterpretation]?.short == RawPixels.sensorData
                            ? .nikonRaw : nil
                    }
                }
            }
        }
    }

    /// Returns a Boolean value that indicates whether the value of a tag starts with a text.
    private func hasText(_ text: String, in value: TIFFValue) -> Result<Bool, ByteReaderError> {
        guard value.count >= text.utf8.count else {
            return .success(false)
        }
        // A text of up to four characters is in the tag itself
        return (value.count > 4 ? offset(in: bytes, at: value.place) : .success(value.place))
            .flatMap { bytes.read(at: $0, count: text.utf8.count) }
            .map { $0.elementsEqual(text.utf8) }
    }

    /// Returns the part of the file that contains the offsets in the value of a tag.
    private func offsets(in value: TIFFValue) -> Result<ByteSection, ByteReaderError> {
        // One offset has four bytes, so it is in the tag itself
        guard value.count > 1 else {
            return bytes.section(at: value.place, count: offsetSize)
        }
        let count = min(value.count, maximumSubdirectoryCount)
        return offset(in: bytes, at: value.place)
            .flatMap { bytes.section(at: $0, count: count * offsetSize) }
    }

    /// Returns the tags of a directory that show the format of a raw image.
    private func directory(
        at offset: Result<Int, ByteReaderError>
    ) -> Result<[TIFFTag: TIFFValue], ByteReaderError> {
        offset.flatMap { directory in
            bytes.integer(UInt16.self, at: directory, order: order).flatMap { count in
                bytes.decode(
                    at: directory + 2,
                    upTo: min(Int(count), maximumTagCount) * tagSize
                ) { tags in values(ofTags: tags, at: directory + 2) }
            }
        }
    }

    /// Returns the values of the tags that show the format of a raw image.
    ///
    /// - Parameters:
    ///   - tags: The bytes of the tags.
    ///   - start: The offset of these bytes in the file.
    private func values(ofTags tags: RawSpan, at start: Int) -> [TIFFTag: TIFFValue] {
        var values: [TIFFTag: TIFFValue] = [:]
        // This is a loop because a closure cannot capture the span
        for offset in stride(from: 0, to: tags.byteCount, by: tagSize) {
            guard let number = tags.integer(UInt16.self, at: offset, order: order),
                let tag = TIFFTag(rawValue: number)
            else {
                continue
            }
            // The end of the file can cut the last tag. Some types need only its number.
            let count = tags.integer(UInt32.self, at: offset + 4, order: order) ?? 0
            values[tag] = TIFFValue(
                count: Int(clamping: count),
                place: start + offset + 8,
                short: tags.integer(UInt16.self, at: offset + 8, order: order) ?? 0
            )
        }
        return values
    }

    /// Reads the offset of a part of the file.
    ///
    /// - Parameters:
    ///   - section: The section that contains the offset.
    ///   - place: The place of the offset in this section.
    private func offset(in section: ByteSection, at place: Int) -> Result<Int, ByteReaderError> {
        section.integer(UInt32.self, at: place, order: order)
            // On a 32-bit device, an offset can be larger than `Int.max`
            .map { Int(clamping: $0) }
    }
}
