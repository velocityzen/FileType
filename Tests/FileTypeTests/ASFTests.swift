import Foundation
import SampleFiles
import Testing

@testable import FileType

@Suite("ASF")
struct ASFTests {
    @Test(
        "the streams of the file decide its type, in any order",
        arguments: [
            ([.audioStream], .wma), ([.videoStream], .wmv),
            ([.audioStream, .videoStream], .wmv), ([.videoStream, .audioStream], .wmv),
            ([.other(count: 100), .audioStream, .other(count: 0), .videoStream], .wmv),
            ([.commandStream, .audioStream, .commandStream], .wma),
            ([.commandStream], .asf), ([.other(count: 100)], .asf), ([], .asf),
        ] as [([ASFObject], FileTypeExtension)]
    )
    func detectsStreams(objects: [ASFObject], type: FileTypeExtension) {
        #expect(FileType.detect(in: ASFObject.file(objects))?.type == type)
    }

    @Test("audio and video are in different groups")
    func groups() {
        let (audio, video) = (ASFObject.file([.audioStream]), ASFObject.file([.videoStream]))
        #expect(FileType.detect(in: audio, matching: .audio)?.type == .wma)
        #expect(FileType.detect(in: audio, matching: .video) == nil)
        #expect(FileType.detect(in: video, matching: .video)?.type == .wmv)
        #expect(FileType.detect(in: video, matching: .audio) == nil)
        #expect(FileType.detect(in: audio, matching: .application) == nil)
        #expect(FileType.detect(in: ASFObject.file([]), matching: .application)?.type == .asf)
    }

    @Test(
        "a damaged object ends the search, and the streams before it decide",
        arguments: [0, 23, 5_000, UInt64(Int.max) - 30, UInt64(Int.max) + 25, .max]
    )
    func damagedSize(size: UInt64) {
        let damage = ASFObject.header(size: size) + ASFObject.videoStream.bytes
        #expect(FileType.detect(in: ASFObject.file([], rest: damage))?.type == .asf)
        #expect(FileType.detect(in: ASFObject.file([.audioStream], rest: damage))?.type == .wma)
        #expect(FileType.detect(in: ASFObject.file([.videoStream], rest: damage))?.type == .wmv)
    }

    @Test("a file that ends inside its header has a type")
    func cutHeader() {
        let file = ASFObject.file([.audioStream, .videoStream])
        let types = (10...file.count).map { FileType.detect(in: file.prefix($0))?.type }
        // A stream has a kind as soon as the 16 bytes for it are there
        let audioEnd = 30 + 40
        let videoEnd = 30 + ASFObject.audioStream.bytes.count + 40
        for (type, count) in zip(types, 10...) {
            #expect(type == (count < audioEnd ? .asf : count < videoEnd ? .wma : .wmv), "\(count)")
        }
    }

    @Test("reads 512 objects at most")
    func limit() {
        let others = { (count: Int) in [ASFObject](repeating: .other(count: 1), count: count) }
        #expect(FileType.detect(in: ASFObject.file(others(511) + [.videoStream]))?.type == .wmv)
        #expect(FileType.detect(in: ASFObject.file(others(512) + [.videoStream]))?.type == .asf)
    }
}
