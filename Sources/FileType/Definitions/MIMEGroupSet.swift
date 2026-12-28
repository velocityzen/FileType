/// A set of MIME groups.
///
/// A search compares the groups of each definition with those that it looks for. This set is one
/// number, so a comparison is much faster than with a `Set`.
struct MIMEGroupSet: OptionSet, Sendable {
    let rawValue: UInt8

    static let audio = MIMEGroupSet([FileTypeMIMEGroup.audio])

    init(rawValue: UInt8) {
        self.rawValue = rawValue
    }

    init(_ groups: [FileTypeMIMEGroup]) {
        self.init(rawValue: groups.reduce(0) { $0 | 1 << $1.bit })
    }
}

extension FileTypeMIMEGroup {
    /// The position of the bit for the group in a ``MIMEGroupSet``.
    fileprivate var bit: UInt8 {
        switch self {
            case .application: 0
            case .audio: 1
            case .font: 2
            case .image: 3
            case .model: 4
            case .text: 5
            case .video: 6
        }
    }
}
