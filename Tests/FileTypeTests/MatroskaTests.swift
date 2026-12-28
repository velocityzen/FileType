import Foundation
import SampleFiles
import Testing

@testable import FileType

@Suite("Matroska")
struct MatroskaTests {
    @Test(
        "the tracks of the file decide its type, in any order",
        arguments: [
            ([.audio], .mka), ([.audio, .audio, .subtitles], .mka), ([.subtitles, .audio], .mka),
            ([.video], .mkv), ([.audio, .video], .mkv), ([.video, .audio], .mkv),
            ([.audio, .subtitles, .video], .mkv), ([.subtitles], .mkv), ([.logo], .mkv), ([], .mkv),
        ] as [([MatroskaElement.Track], FileTypeExtension)]
    )
    func detectsTracks(tracks: [MatroskaElement.Track], type: FileTypeExtension) {
        #expect(FileType.detect(in: MatroskaElement.file([.tracks(tracks)]))?.type == type)
        let late: [MatroskaElement] = [.void(count: 90), .cluster, .tracks(tracks), .cluster]
        #expect(FileType.detect(in: MatroskaElement.file(late))?.type == type)
        // A WebM file has one type for audio and video
        #expect(
            FileType.detect(in: MatroskaElement.file(late, documentType: "webm"))?.type == .webm
        )
    }

    @Test("a file without a list of tracks is a video")
    func noTracks() {
        #expect(FileType.detect(in: MatroskaElement.file([]))?.type == .mkv)
        #expect(FileType.detect(in: MatroskaElement.file([.cluster]))?.type == .mkv)
    }

    @Test("audio and video are in different groups")
    func groups() {
        let audio = MatroskaElement.file([.tracks([.audio])])
        let video = MatroskaElement.file([.tracks([.audio, .video])])
        #expect(FileType.detect(in: audio, matching: .audio)?.mime == "audio/x-matroska")
        #expect(FileType.detect(in: audio, matching: .video) == nil)
        #expect(FileType.detect(in: video, matching: .video)?.mime == "video/x-matroska")
        #expect(FileType.detect(in: video, matching: .audio) == nil)
    }

    @Test("the kind of a track can have up to 8 bytes", arguments: 1...8)
    func longKind(count: Int) {
        let kind = { (value: UInt8) in
            MatroskaElement.element([0x83], Data(count: count - 1) + [value], sizes: 1)
        }
        #expect(FileType.detect(in: Self.file(tracks: [kind(2)]))?.type == .mka)
        #expect(FileType.detect(in: Self.file(tracks: [kind(2), kind(1)]))?.type == .mkv)
    }

    @Test("other elements in the list of the tracks are not tracks", arguments: [0xEC, 0xBF])
    func otherElementsInTheList(name: UInt8) {
        // The content of the unused space or of the checksum looks like the kind of a video track
        let other = MatroskaElement.element([name], Data([0x83, 0x81, 0x01, 0x00]), sizes: 1)
        let tracks = other + MatroskaElement.Track.audio.bytes + other
        let list = MatroskaElement.element([0x16, 0x54, 0xAE, 0x6B], tracks)
        #expect(FileType.detect(in: MatroskaElement.file([], rest: list))?.type == .mka)
    }

    @Test("a file with an unknown size has a type")
    func unknownSize() {
        // A live recording has no size, because the program that writes it does not know the end
        let header = MatroskaElement.file([]).dropLast(4)
        let unknown = Data([0x01, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF])
        let file = header + unknown + MatroskaElement.tracks([.audio]).bytes
        #expect(FileType.detect(in: file)?.type == .mka)
        #expect(FileType.detect(in: file + MatroskaElement.cluster.bytes)?.type == .mka)
    }

    @Test(
        "a file with damaged tracks is a video",
        arguments: [
            [0x00], [0x08, 0x81, 0x00], [0xAE, 0x00], [0xAE, 0x85, 0x83], [0xAE, 0x82, 0x83, 0x82],
            [0xAE, 0x81, 0x00],
        ] as [[UInt8]]
    )
    func damagedTracks(damage: [UInt8]) {
        // The size of the list is correct, but an element in it is not
        let tracks = MatroskaElement.Track.audio.bytes + damage + [0x00, 0x00]
        let list = MatroskaElement.element([0x16, 0x54, 0xAE, 0x6B], tracks)
        #expect(FileType.detect(in: MatroskaElement.file([], rest: list))?.type == .mkv)
        // Damage after the list does not change the type
        let file = MatroskaElement.file([.tracks([.audio])], rest: Data(damage))
        #expect(FileType.detect(in: file)?.type == .mka)
    }

    @Test("a file is audio only if its list of tracks is complete")
    func cutFile() {
        let file = MatroskaElement.file([.tracks([.audio, .subtitles]), .cluster])
        let end = file.count - MatroskaElement.cluster.bytes.count
        for count in 15...file.count {
            let type = FileType.detect(in: file.prefix(count))?.type
            #expect(type == (count < end ? .mkv : .mka), "\(count)")
        }
    }

    @Test("reads 256 elements of each part at most")
    func limit() {
        let voids = { (count: Int) in [MatroskaElement](repeating: .void(count: 1), count: count) }
        let tracks = MatroskaElement.tracks([.audio])
        #expect(FileType.detect(in: MatroskaElement.file(voids(255) + [tracks]))?.type == .mka)
        #expect(FileType.detect(in: MatroskaElement.file(voids(256) + [tracks]))?.type == .mkv)
    }

    /// Returns a file with one track for each content.
    private static func file(tracks: [Data]) -> Data {
        let entries = tracks.map { MatroskaElement.element([0xAE], $0) }.reduce(Data(), +)
        return MatroskaElement.file(
            [],
            rest: MatroskaElement.element([0x16, 0x54, 0xAE, 0x6B], entries)
        )
    }
}
