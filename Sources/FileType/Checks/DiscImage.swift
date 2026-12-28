import Bytes

/// The offset of the first volume descriptor, which describes the disc.
///
/// The standard reserves the 32 KB before it for the system, so they can contain any data.
private let descriptorOffset = 32_768
/// The name of the standard, which comes after the first byte of the volume descriptor.
private let standardName: Signature = .text("CD001", at: 1)

extension Check {
    /// A test for ISO 9660 disc images.
    static let discImageDescriptor = Check(
        reads: .prefix(descriptorOffset + standardName.length)
    ) { file in
        file.decode(at: descriptorOffset, upTo: standardName.length) { descriptor in
            standardName.matches(descriptor)
        }
    }
}
