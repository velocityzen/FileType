/// A format that the rules can tell apart from the others.
///
/// This is finer than ``FileTypeExtension``. For example, a HEIC image and a HEIC sequence have the
/// same extension, but not the same MIME type.
enum Format: CaseIterable, Sendable {
    case aac, ac3, ace, ai, aif, ali, amr, ape, apk, apng, ar, arj, arr, arw, asar, asf, avi,
        avif, avro, ble, bmp, bpg, bz2, cab, cfb, chm, cpio, cr2, cr3, crx, cur, dat, dcm,
        deb, dmg, dng, docm, docx, dotm, dotx, drc, dsf, dwg, eot, elf, eps, epub, exe, f4a,
        f4b, f4p, f4v, fbx, flac, flif, flv, gif, glb, gz, heif, heifSequence, heic,
        heicSequence, icc, ico, ics, icns, ism, indd, it, j2c, jar, jp2, jpg, jls, jmp, jpm,
        jpx, jxl, jxr, ktx, lnk, lz, lz4, lzh, m3u, m4a, m4b, m4p, m4v, macho, mid, mie,
        mj2, mkv, mobi, mov, mp1, mp2, mp3, mp4, mpd, mpc, mpg, mp1s, mp2p, mts, mxf, nef,
        nes, odg, odp, ods, odt, oga, ogg, ogm, ogv, ogx, otg, opus, orf, otf, otp, ots,
        ott, parquet, pcap, pdf, pgp, png, ppsm, ppsx, potm, potx, pst, pptm, pptx, ps, psd,
        qcp, raf, rar, reg, rm, rpm, rtf, rw2, s3m, sav, sevenz, shp, skp, spx, sql, stl,
        swf, tar, threeg2, threegp, threemf, tif, ttc, ttf, vcf, vsdx, voc, vtt, wasm, wav,
        webm, webp, woff, woff2, wv, xcf, xlsm, xlsx, xm, xml, xpi, xltm, xltx, xz, Z, zip,
        zst
}

extension Format {
    /// The extension and the MIME type of the format.
    var fileType: FileType {
        switch self {
            case .aac: FileType(type: .aac, ext: "aac", mime: "audio/aac")
            case .ac3: FileType(type: .ac3, ext: "ac3", mime: "audio/vnd.dolby.dd-raw")
            case .ace: FileType(type: .ace, ext: "ace", mime: "application/x-ace-compressed")
            case .ai: FileType(type: .ai, ext: "ai", mime: "application/postscript")
            case .aif: FileType(type: .aif, ext: "aif", mime: "audio/aiff")
            // This library made the MIME type
            case .ali: FileType(type: .ali, ext: "alias", mime: "application/x.apple.alias")
            case .amr: FileType(type: .amr, ext: "amr", mime: "audio/amr")
            case .ape: FileType(type: .ape, ext: "ape", mime: "audio/ape")
            case .apk:
                FileType(
                    type: .apk, ext: "apk",
                    mime: "application/vnd.android.package-archive"
                )
            case .apng: FileType(type: .apng, ext: "apng", mime: "image/apng")
            case .ar: FileType(type: .ar, ext: "ar", mime: "application/x-unix-archive")
            case .arj: FileType(type: .arj, ext: "arj", mime: "application/x-arj")
            case .arr: FileType(type: .arr, ext: "arrow", mime: "application/x-apache-arrow")
            case .arw: FileType(type: .arw, ext: "arw", mime: "image/x-sony-arw")
            case .asar: FileType(type: .asar, ext: "asar", mime: "application/x-asar")
            case .asf: FileType(type: .asf, ext: "asf", mime: "application/vnd.ms-asf")
            case .avi: FileType(type: .avi, ext: "avi", mime: "video/vnd.avi")
            case .avif: FileType(type: .avif, ext: "avif", mime: "image/avif")
            case .avro: FileType(type: .avro, ext: "avro", mime: "application/avro")
            case .ble: FileType(type: .ble, ext: "blend", mime: "application/x-blender")
            case .bmp: FileType(type: .bmp, ext: "bmp", mime: "image/bmp")
            case .bpg: FileType(type: .bpg, ext: "bpg", mime: "image/bpg")
            case .bz2: FileType(type: .bz2, ext: "bz2", mime: "application/x-bzip2")
            case .cab: FileType(type: .cab, ext: "cab", mime: "application/vnd.ms-cab-compressed")
            case .cfb: FileType(type: .cfb, ext: "cfb", mime: "application/x-cfb")
            case .chm: FileType(type: .chm, ext: "chm", mime: "application/vnd.ms-htmlhelp")
            case .cpio: FileType(type: .cpio, ext: "cpio", mime: "application/x-cpio")
            case .cr2: FileType(type: .cr2, ext: "cr2", mime: "image/x-canon-cr2")
            case .cr3: FileType(type: .cr3, ext: "cr3", mime: "image/x-canon-cr3")
            case .crx:
                FileType(
                    type: .crx, ext: "crx",
                    mime: "application/x-google-chrome-extension"
                )
            case .cur: FileType(type: .cur, ext: "cur", mime: "image/x-icon")
            case .dat:
                FileType(
                    type: .dat, ext: "dat",
                    mime: "application/x-ft-windows-registry-hive"
                )
            case .dcm: FileType(type: .dcm, ext: "dcm", mime: "application/dicom")
            case .deb: FileType(type: .deb, ext: "deb", mime: "application/x-deb")
            case .dmg: FileType(type: .dmg, ext: "dmg", mime: "application/x-apple-diskimage")
            case .dng: FileType(type: .dng, ext: "dng", mime: "image/x-adobe-dng")
            case .docm:
                FileType(
                    type: .docm, ext: "docm",
                    mime: "application/vnd.ms-word.document.macroenabled.12"
                )
            case .docx:
                FileType(
                    type: .docx, ext: "docx",
                    mime: "application/vnd.openxmlformats-officedocument.wordprocessingml.document"
                )
            case .dotm:
                FileType(
                    type: .dotm, ext: "dotm",
                    mime: "application/vnd.ms-word.template.macroenabled.12"
                )
            case .dotx:
                FileType(
                    type: .dotx, ext: "dotx",
                    mime: "application/vnd.openxmlformats-officedocument.wordprocessingml.template"
                )
            case .drc: FileType(type: .drc, ext: "drc", mime: "application/vnd.google.draco")
            // This MIME type is not a standard
            case .dsf: FileType(type: .dsf, ext: "dsf", mime: "audio/x-dsf")
            case .dwg: FileType(type: .dwg, ext: "dwg", mime: "image/vnd.dwg")
            case .eot: FileType(type: .eot, ext: "eot", mime: "application/vnd.ms-fontobject")
            case .elf: FileType(type: .elf, ext: "elf", mime: "application/x-elf")
            case .eps: FileType(type: .eps, ext: "eps", mime: "application/eps")
            case .epub: FileType(type: .epub, ext: "epub", mime: "application/epub+zip")
            case .exe: FileType(type: .exe, ext: "exe", mime: "application/x-msdownload")
            case .f4a: FileType(type: .f4a, ext: "f4a", mime: "audio/mp4")
            case .f4b: FileType(type: .f4b, ext: "f4b", mime: "audio/mp4")
            case .f4p: FileType(type: .f4p, ext: "f4p", mime: "video/mp4")
            case .f4v: FileType(type: .f4v, ext: "f4v", mime: "video/mp4")
            case .fbx: FileType(type: .fbx, ext: "fbx", mime: "application/x.autodesk.fbx")
            case .flac: FileType(type: .flac, ext: "flac", mime: "audio/x-flac")
            case .flif: FileType(type: .flif, ext: "flif", mime: "image/flif")
            case .flv: FileType(type: .flv, ext: "flv", mime: "video/x-flv")
            case .gif: FileType(type: .gif, ext: "gif", mime: "image/gif")
            case .glb: FileType(type: .glb, ext: "glb", mime: "model/gltf-binary")
            case .gz: FileType(type: .gz, ext: "gz", mime: "application/gzip")
            case .heif: FileType(type: .heic, ext: "heic", mime: "image/heif")
            case .heifSequence: FileType(type: .heic, ext: "heic", mime: "image/heif-sequence")
            case .heic: FileType(type: .heic, ext: "heic", mime: "image/heic")
            case .heicSequence: FileType(type: .heic, ext: "heic", mime: "image/heic-sequence")
            case .icc: FileType(type: .icc, ext: "icc", mime: "application/vnd.iccprofile")
            case .ico: FileType(type: .ico, ext: "ico", mime: "image/x-icon")
            case .ics: FileType(type: .ics, ext: "ics", mime: "text/calendar")
            case .icns: FileType(type: .icns, ext: "icns", mime: "image/icns")
            case .ism: FileType(type: .ism, ext: "ism", mime: "application/vnd.ms-sstr+xml")
            case .indd: FileType(type: .indd, ext: "indd", mime: "application/x-indesign")
            case .it: FileType(type: .it, ext: "it", mime: "audio/x-it")
            case .j2c: FileType(type: .j2c, ext: "j2c", mime: "image/j2c")
            case .jar: FileType(type: .jar, ext: "jar", mime: "application/java-archive")
            case .jp2: FileType(type: .jp2, ext: "jp2", mime: "image/jp2")
            case .jpg: FileType(type: .jpg, ext: "jpg", mime: "image/jpeg")
            case .jls: FileType(type: .jls, ext: "jls", mime: "image/jls")
            case .jmp: FileType(type: .jmp, ext: "jmp", mime: "application/x-jmp-data")
            case .jpm: FileType(type: .jpm, ext: "jpm", mime: "image/jpm")
            case .jpx: FileType(type: .jpx, ext: "jpx", mime: "image/jpx")
            case .jxl: FileType(type: .jxl, ext: "jxl", mime: "image/jxl")
            case .jxr: FileType(type: .jxr, ext: "jxr", mime: "image/vnd.ms-photo")
            case .ktx: FileType(type: .ktx, ext: "ktx", mime: "image/ktx")
            // This library made the MIME type
            case .lnk: FileType(type: .lnk, ext: "lnk", mime: "application/x.ms.shortcut")
            case .lz: FileType(type: .lz, ext: "lz", mime: "application/x-lzip")
            case .lz4: FileType(type: .lz4, ext: "lz4", mime: "application/x-lz4")
            case .lzh: FileType(type: .lzh, ext: "lzh", mime: "application/x-lzh-compressed")
            case .m3u: FileType(type: .m3u, ext: "m3u", mime: "application/vnd.apple.mpegurl")
            case .m4a: FileType(type: .m4a, ext: "m4a", mime: "audio/x-m4a")
            case .m4b: FileType(type: .m4b, ext: "m4b", mime: "audio/mp4")
            case .m4p: FileType(type: .m4p, ext: "m4p", mime: "video/mp4")
            case .m4v: FileType(type: .m4v, ext: "m4v", mime: "video/x-m4v")
            case .macho: FileType(type: .macho, ext: "macho", mime: "application/x-mach-binary")
            case .mid: FileType(type: .mid, ext: "mid", mime: "audio/midi")
            case .mie: FileType(type: .mie, ext: "mie", mime: "application/x-mie")
            case .mj2: FileType(type: .mj2, ext: "mj2", mime: "image/mj2")
            case .mkv: FileType(type: .mkv, ext: "mkv", mime: "video/x-matroska")
            case .mobi: FileType(type: .mobi, ext: "mobi", mime: "application/x-mobipocket-ebook")
            case .mov: FileType(type: .mov, ext: "mov", mime: "video/quicktime")
            case .mp1: FileType(type: .mp1, ext: "mp1", mime: "audio/mpeg")
            case .mp2: FileType(type: .mp2, ext: "mp2", mime: "audio/mpeg")
            case .mp3: FileType(type: .mp3, ext: "mp3", mime: "audio/mpeg")
            case .mp4: FileType(type: .mp4, ext: "mp4", mime: "video/mp4")
            case .mpd: FileType(type: .mpd, ext: "mpd", mime: "video/vnd.mpeg.dash.mpd")
            case .mpc: FileType(type: .mpc, ext: "mpc", mime: "audio/x-musepack")
            case .mpg: FileType(type: .mpg, ext: "mpg", mime: "video/mpeg")
            // The extension can also be ps or mpeg
            case .mp1s: FileType(type: .mpg, ext: "mpg", mime: "video/MP1S")
            // The extension can also be m2p, vob or sub
            case .mp2p: FileType(type: .mpg, ext: "mpg", mime: "video/MP2P")
            case .mts: FileType(type: .mts, ext: "mts", mime: "video/mp2t")
            case .mxf: FileType(type: .mxf, ext: "mxf", mime: "application/mxf")
            case .nef: FileType(type: .nef, ext: "nef", mime: "image/x-nikon-nef")
            case .nes: FileType(type: .nes, ext: "nes", mime: "application/x-nintendo-nes-rom")
            case .odg:
                FileType(
                    type: .odg, ext: "odg",
                    mime: "application/vnd.oasis.opendocument.graphics"
                )
            case .odp:
                FileType(
                    type: .odp, ext: "odp",
                    mime: "application/vnd.oasis.opendocument.presentation"
                )
            case .ods:
                FileType(
                    type: .ods, ext: "ods",
                    mime: "application/vnd.oasis.opendocument.spreadsheet"
                )
            case .odt:
                FileType(
                    type: .odt, ext: "odt",
                    mime: "application/vnd.oasis.opendocument.text"
                )
            case .oga: FileType(type: .oga, ext: "oga", mime: "audio/ogg")
            case .ogg: FileType(type: .ogg, ext: "ogg", mime: "audio/ogg")
            case .ogm: FileType(type: .ogm, ext: "ogm", mime: "video/ogg")
            case .ogv: FileType(type: .ogv, ext: "ogv", mime: "video/ogg")
            case .ogx: FileType(type: .ogx, ext: "ogx", mime: "application/ogg")
            case .otg:
                FileType(
                    type: .otg, ext: "otg",
                    mime: "application/vnd.oasis.opendocument.graphics-template"
                )
            case .opus: FileType(type: .opus, ext: "opus", mime: "audio/opus")
            case .orf: FileType(type: .orf, ext: "orf", mime: "image/x-olympus-orf")
            case .otf: FileType(type: .otf, ext: "otf", mime: "font/otf")
            case .otp:
                FileType(
                    type: .otp, ext: "otp",
                    mime: "application/vnd.oasis.opendocument.presentation-template"
                )
            case .ots:
                FileType(
                    type: .ots, ext: "ots",
                    mime: "application/vnd.oasis.opendocument.spreadsheet-template"
                )
            case .ott:
                FileType(
                    type: .ott, ext: "ott",
                    mime: "application/vnd.oasis.opendocument.text-template"
                )
            case .parquet:
                FileType(
                    type: .parquet, ext: "parquet",
                    mime: "application/vnd.apache.parquet"
                )
            case .pcap: FileType(type: .pcap, ext: "pcap", mime: "application/vnd.tcpdump.pcap")
            case .pdf: FileType(type: .pdf, ext: "pdf", mime: "application/pdf")
            case .pgp: FileType(type: .pgp, ext: "pgp", mime: "application/pgp-encrypted")
            case .png: FileType(type: .png, ext: "png", mime: "image/png")
            case .ppsm:
                FileType(
                    type: .ppsm, ext: "ppsm",
                    mime: "application/vnd.ms-powerpoint.slideshow.macroenabled.12"
                )
            case .ppsx:
                FileType(
                    type: .ppsx, ext: "ppsx",
                    mime: "application/vnd.openxmlformats-officedocument.presentationml.slideshow"
                )
            case .potm:
                FileType(
                    type: .potm, ext: "potm",
                    mime: "application/vnd.ms-powerpoint.template.macroenabled.12"
                )
            case .potx:
                FileType(
                    type: .potx, ext: "potx",
                    mime: "application/vnd.openxmlformats-officedocument.presentationml.template"
                )
            case .pst: FileType(type: .pst, ext: "pst", mime: "application/vnd.ms-outlook")
            case .pptm:
                FileType(
                    type: .pptm, ext: "pptm",
                    mime: "application/vnd.ms-powerpoint.presentation.macroenabled.12"
                )
            case .pptx:
                FileType(
                    type: .pptx, ext: "pptx",
                    mime:
                        "application/vnd.openxmlformats-officedocument.presentationml.presentation"
                )
            case .ps: FileType(type: .ps, ext: "ps", mime: "application/postscript")
            case .psd: FileType(type: .psd, ext: "psd", mime: "image/vnd.adobe.photoshop")
            case .qcp: FileType(type: .qcp, ext: "qcp", mime: "audio/qcelp")
            case .raf: FileType(type: .raf, ext: "raf", mime: "image/x-fujifilm-raf")
            case .rar: FileType(type: .rar, ext: "rar", mime: "application/x-rar-compressed")
            case .reg: FileType(type: .reg, ext: "reg", mime: "application/x-ms-regedit")
            case .rm: FileType(type: .rm, ext: "rm", mime: "application/vnd.rn-realmedia")
            case .rpm: FileType(type: .rpm, ext: "rpm", mime: "application/x-rpm")
            case .rtf: FileType(type: .rtf, ext: "rtf", mime: "application/rtf")
            case .rw2: FileType(type: .rw2, ext: "rw2", mime: "image/x-panasonic-rw2")
            case .s3m: FileType(type: .s3m, ext: "s3m", mime: "audio/x-s3m")
            case .sav: FileType(type: .sav, ext: "sav", mime: "application/x-spss-sav")
            case .sevenz: FileType(type: .sevenz, ext: "7z", mime: "application/x-7z-compressed")
            case .shp: FileType(type: .shp, ext: "shp", mime: "application/x-esri-shape")
            case .skp: FileType(type: .skp, ext: "skp", mime: "application/vnd.sketchup.skp")
            case .spx: FileType(type: .spx, ext: "spx", mime: "audio/ogg")
            case .sql: FileType(type: .sql, ext: "sqlite", mime: "application/x-sqlite3")
            case .stl: FileType(type: .stl, ext: "stl", mime: "model/stl")
            case .swf: FileType(type: .swf, ext: "swf", mime: "application/x-shockwave-flash")
            case .tar: FileType(type: .tar, ext: "tar", mime: "application/x-tar")
            case .threeg2: FileType(type: .threeg2, ext: "3g2", mime: "video/3gpp2")
            case .threegp: FileType(type: .threegp, ext: "3gp", mime: "video/3gpp")
            case .threemf: FileType(type: .threemf, ext: "3mf", mime: "model/3mf")
            case .tif: FileType(type: .tif, ext: "tif", mime: "image/tiff")
            case .ttc: FileType(type: .ttc, ext: "ttc", mime: "font/collection")
            case .ttf: FileType(type: .ttf, ext: "ttf", mime: "font/ttf")
            case .vcf: FileType(type: .vcf, ext: "vcf", mime: "text/vcard")
            case .vsdx: FileType(type: .vsdx, ext: "vsdx", mime: "application/vnd.visio")
            case .voc: FileType(type: .voc, ext: "voc", mime: "audio/x-voc")
            case .vtt: FileType(type: .vtt, ext: "vtt", mime: "text/vtt")
            case .wasm: FileType(type: .wasm, ext: "wasm", mime: "application/wasm")
            case .wav: FileType(type: .wav, ext: "wav", mime: "audio/vnd.wave")
            case .webm: FileType(type: .webm, ext: "webm", mime: "video/webm")
            case .webp: FileType(type: .webp, ext: "webp", mime: "image/webp")
            case .woff: FileType(type: .woff, ext: "woff", mime: "font/woff")
            case .woff2: FileType(type: .woff2, ext: "woff2", mime: "font/woff2")
            case .wv: FileType(type: .wv, ext: "wv", mime: "audio/wavpack")
            case .xcf: FileType(type: .xcf, ext: "xcf", mime: "image/x-xcf")
            case .xlsm:
                FileType(
                    type: .xlsm, ext: "xlsm",
                    mime: "application/vnd.ms-excel.sheet.macroenabled.12"
                )
            case .xlsx:
                FileType(
                    type: .xlsx, ext: "xlsx",
                    mime: "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet"
                )
            case .xm: FileType(type: .xm, ext: "xm", mime: "audio/x-xm")
            case .xml: FileType(type: .xml, ext: "xml", mime: "application/xml")
            case .xpi: FileType(type: .xpi, ext: "xpi", mime: "application/x-xpinstall")
            case .xltm:
                FileType(
                    type: .xltm, ext: "xltm",
                    mime: "application/vnd.ms-excel.template.macroenabled.12"
                )
            case .xltx:
                FileType(
                    type: .xltx, ext: "xltx",
                    mime: "application/vnd.openxmlformats-officedocument.spreadsheetml.template"
                )
            case .xz: FileType(type: .xz, ext: "xz", mime: "application/x-xz")
            case .Z: FileType(type: .Z, ext: "Z", mime: "application/x-compress")
            case .zip: FileType(type: .zip, ext: "zip", mime: "application/zip")
            case .zst: FileType(type: .zst, ext: "zst", mime: "application/zstd")
        }
    }
}
