import Bytes
import Foundation
import Testing

@testable import FileType

/// Tests for the raw images from cameras that are TIFF files.
@Suite("Raw images in TIFF files")
struct TIFFTests {
    private static let bothOrders: [ByteOrder] = [.littleEndian, .bigEndian]

    /// The value of the tag PhotometricInterpretation for the data of the sensor.
    private static let sensorData: UInt32 = 32_803
    /// The value for the data of a sensor without colors.
    private static let linearRaw: UInt32 = 34_892
    private static let rgb: UInt32 = 2

    private static let nikon = TIFFSample.Tag.text(271, "NIKON CORPORATION")
    private static let notCompressed = TIFFSample.Tag.short(259, 1)
    private static let jpeg = TIFFSample.Tag.short(259, 6)
    private static let printImageMatching = TIFFSample.Tag.short(50_341, 0)
    private static let dngVersion = TIFFSample.Tag.short(50_706, 0x0101)

    @Test("the version of DNG decides the type, in both byte orders", arguments: bothOrders)
    func dng(order: ByteOrder) {
        #expect(type([Self.dngVersion], order) == .dng)
        // These tags of the camera stay in the image if a program makes a DNG from it
        #expect(type([Self.printImageMatching, Self.dngVersion], order) == .dng)
        let tags = [Self.notCompressed, Self.nikon, Self.dngVersion]
        #expect(type(tags, order, images: [Self.sensorData]) == .dng)
    }

    @Test("an image from a Sony camera has the name of the company and the tag for printers")
    func arw() {
        let tags = [TIFFSample.Tag.text(271, "SONY"), Self.printImageMatching]
        #expect(type(tags, .littleEndian) == .arw)
        // The end of the text can be missing, and then the text is in the tag itself
        let shortText = TIFFSample.Tag(number: 271, type: 2, count: 4, 0x594E_4F53)
        #expect(type([shortText, Self.printImageMatching], .littleEndian) == .arw)
        // The raw images of Sony cameras are little-endian, so a program made this image
        #expect(type(tags, .bigEndian) == .tif)
        #expect(type([.text(271, "SONY")], .littleEndian) == .tif)
    }

    @Test(
        "an image from another camera can also have the tag for printers",
        arguments: ["OLYMPUS IMAGING CORP.", "CASIO COMPUTER CO.,LTD.", "PENTAX", "SON", ""],
        bothOrders
    )
    func otherCompaniesWithTheTagForPrinters(make: String, order: ByteOrder) {
        let tags = [TIFFSample.Tag.text(271, make), Self.printImageMatching]
        #expect(type(tags, order) == .tif)
        #expect(type([Self.printImageMatching], order) == .tif)
    }

    @Test("a raw image from a Pentax camera can have the tag for printers", arguments: bothOrders)
    func pefWithTheTagForPrinters(order: ByteOrder) {
        let name = TIFFSample.Tag.text(271, "PENTAX Corporation")
        let tags = [.short(262, Self.sensorData), name, Self.printImageMatching]
        #expect(type(tags, order) == .pef)
    }

    @Test("an image from a Nikon camera has the data of the sensor", arguments: bothOrders)
    func nef(order: ByteOrder) {
        let tags = [Self.notCompressed, Self.nikon]
        #expect(type(tags, order, images: [Self.sensorData]) == .nef)
        #expect(type(tags, order, images: [Self.rgb, Self.sensorData]) == .nef)
        #expect(type(tags, order, images: [Self.rgb, Self.rgb, Self.sensorData]) == .nef)
        // Some models write a shorter name
        let shortName = [Self.notCompressed, .text(271, "NIKON")]
        #expect(type(shortName, order, images: [Self.sensorData]) == .nef)
    }

    @Test("other images of a Nikon camera are TIFF images", arguments: bothOrders)
    func otherNikonImages(order: ByteOrder) {
        let tags = [Self.notCompressed, Self.nikon]
        // An image that Nikon software exports
        #expect(type(tags, order) == .tif)
        #expect(type(tags, order, images: [Self.rgb]) == .tif)
        // An NRW image, which has a JPEG in its first directory
        #expect(type([Self.jpeg, Self.nikon], order, images: [Self.sensorData]) == .tif)
    }

    @Test(
        "an image from a Pentax camera has the data of the sensor in its first directory",
        arguments: [
            "PENTAX", "PENTAX Corporation ", "RICOH IMAGING COMPANY, LTD.  ", "SAMSUNG TECHWIN",
        ],
        bothOrders
    )
    func pef(make: String, order: ByteOrder) {
        let name = TIFFSample.Tag.text(271, make)
        for pixels in [Self.sensorData, Self.linearRaw] {
            #expect(type([.short(262, pixels), name], order) == .pef)
            // The image can also have the parts of a photo with pixel shift
            #expect(type([.short(262, pixels), name], order, images: [pixels, pixels]) == .pef)
            #expect(type([.short(262, pixels), name, Self.dngVersion], order) == .dng)
        }
        // A program made this image from the raw image
        #expect(type([.short(262, Self.rgb), name], order) == .tif)
        #expect(type([name], order) == .tif)
    }

    @Test(
        "the data of the sensor in the first directory does not show the company",
        arguments: ["PENT", "NIKON CORPORATION", "SAMSUNG", "Canon", ""]
    )
    func otherCompaniesWithSensorData(make: String) {
        #expect(type([.short(262, Self.sensorData), .text(271, make)], .bigEndian) == .tif)
        #expect(type([.short(262, Self.sensorData)], .bigEndian) == .tif)
    }

    @Test(
        "the data of a sensor alone does not show the company",
        arguments: ["PENTAX Corporation", "NIK", ""]
    )
    func otherCompanies(name: String) {
        let tags = [Self.notCompressed, .text(271, name)]
        #expect(type(tags, .bigEndian, images: [Self.sensorData]) == .tif)
        #expect(type([Self.notCompressed], .bigEndian, images: [Self.sensorData]) == .tif)
    }

    @Test("a raw image that ends too early is a TIFF image", arguments: bothOrders)
    func cutImage(order: ByteOrder) {
        let tags = [Self.notCompressed, Self.nikon]
        let file = TIFFSample(order: order, tags: tags, images: [Self.rgb, Self.sensorData]).bytes
        #expect(FileType.detect(in: file)?.type == .nef)
        for count in 4..<file.count - 12 {
            #expect(FileType.detect(in: file.prefix(count))?.type == .tif, "\(count) bytes")
        }
    }

    @Test("the check reads at most eight directories in the first one", arguments: bothOrders)
    func manyDirectories(order: ByteOrder) {
        let tags = [Self.notCompressed, Self.nikon]
        let previews = { (count: Int) in Array(repeating: Self.rgb, count: count) }
        #expect(type(tags, order, images: previews(7) + [Self.sensorData]) == .nef)
        #expect(type(tags, order, images: previews(8) + [Self.sensorData]) == .tif)
        // A damaged file can have a much larger number
        let directories = TIFFSample.Tag(number: 330, type: 4, count: .max, 8)
        #expect(type(tags + [directories], order) == .tif)
    }

    private func type(
        _ tags: [TIFFSample.Tag],
        _ order: ByteOrder,
        images: [UInt32] = []
    ) -> FileTypeExtension? {
        FileType.detect(in: TIFFSample(order: order, tags: tags, images: images).bytes)?.type
    }
}

/// A TIFF file without pixels.
private struct TIFFSample {
    let order: ByteOrder
    /// The tags of the first directory.
    let tags: [Tag]
    /// The PhotometricInterpretation of each image in the first directory.
    var images: [UInt32] = []

    struct Tag {
        let number: UInt16
        let type: UInt16
        let count: UInt32
        /// The value, or the offset of the value.
        var value: UInt32
        /// The value, if it is a text.
        var text: String?

        init(number: UInt16, type: UInt16, count: UInt32, _ value: UInt32, text: String? = nil) {
            self.number = number
            self.type = type
            self.count = count
            self.value = value
            self.text = text
        }

        static func short(_ number: UInt16, _ value: UInt32) -> Tag {
            Tag(number: number, type: 3, count: 1, value)
        }

        static func text(_ number: UInt16, _ text: String) -> Tag {
            Tag(number: number, type: 2, count: UInt32(text.utf8.count + 1), 0, text: text)
        }
    }

    /// The bytes of the file: the header, the first directory, the texts, the offsets of the
    /// images, and their directories.
    var bytes: Data {
        let tagCount = tags.count + (images.isEmpty ? 0 : 1)
        var next = 8 + directorySize(tagCount)

        var texts = Data()
        var placedTags = tags.map { tag in
            guard let text = tag.text else {
                return tag
            }
            var placed = tag
            placed.value = UInt32(next + texts.count)
            texts += Data(text.utf8) + [0]
            return placed
        }
        next += texts.count

        // One offset is in the tag itself, and the tag has the place of several ones
        let list = images.count > 1 ? images.count * 4 : 0
        let offsets = images.indices.map { UInt32(next + list + $0 * directorySize(1)) }
        if let first = offsets.first {
            let value = images.count > 1 ? UInt32(next) : first
            placedTags.append(Tag(number: 330, type: 4, count: UInt32(images.count), value))
        }
        placedTags.sort { $0.number < $1.number }

        return Data(order == .bigEndian ? "MM".utf8 : "II".utf8) + number(UInt16(42))
            + number(UInt32(8)) + directory(placedTags) + texts
            + (list > 0 ? offsets.map(number).reduce(Data(), +) : Data())
            + images.map { directory([.short(262, $0)]) }.reduce(Data(), +)
    }

    /// The size of a directory: the number of its tags, the tags, and the offset of the next one.
    private func directorySize(_ tagCount: Int) -> Int {
        2 + tagCount * 12 + 4
    }

    private func directory(_ tags: [Tag]) -> Data {
        number(UInt16(tags.count))
            + tags.map { tag in
                number(tag.number) + number(tag.type) + number(tag.count)
                    + (tag.type == 3
                        ? number(UInt16(tag.value)) + Data(count: 2) : number(tag.value))
            }
            .reduce(Data(), +)
            + number(UInt32(0))
    }

    private func number(_ value: some FixedWidthInteger) -> Data {
        withUnsafeBytes(of: order == .bigEndian ? value.bigEndian : value.littleEndian) { Data($0) }
    }
}
