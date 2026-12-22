import Foundation

/// MP4 and QuickTime videos, songs and voice memos, and the HEIC and AVIF pictures built the same way. Boxes that are not needed become empty
/// `free` boxes of the same size.
struct PhnoMp4Scrub {
    typealias Edit = PhnoMediaScrub.Edit
    typealias Unreadable = PhnoMediaScrub.Unreadable

    private struct Box {
        let name: String
        let at: Int
        let body: Int
        let end: Int
    }

    private struct Extent {
        let at: Int
        let count: Int
        let isInline: Bool
    }

    /// The boxes a player needs, by the box they are in; every other one (udta, meta, uuid, maker boxes) goes.
    private static let top: Set<String> = ["ftyp", "moov", "mdat", "moof", "mfra", "sidx", "styp"]
    private static let topOfPicture: Set<String> = ["ftyp", "moov", "mdat", "meta"]
    private static let children: [String: Set<String>] = [
        "moov": ["mvhd", "trak", "mvex"],
        "trak": ["tkhd", "mdia", "edts", "tref", "tapt"],
        "mdia": ["mdhd", "hdlr", "minf", "elng"],
        "minf": ["vmhd", "smhd", "nmhd", "sthd", "gmhd", "dinf", "stbl", "hdlr"],
        "dinf": ["dref"],
        "stbl": ["stsd", "stts", "ctts", "cslg", "stsc", "stsz", "stz2", "stco", "co64", "stss", "stps", "sdtp", "sbgp", "sgpd", "saiz", "saio", "subs"],
        "moof": ["mfhd", "traf"],
        "traf": ["tfhd", "tfdt", "trun", "sbgp", "sgpd", "saiz", "saio", "subs", "senc"]
    ]
    private static let pictureBrands: Set<String> = ["heic", "heix", "hevc", "hevx", "heim", "heis", "mif1", "mif2", "msf1", "avif", "avis"]
    private static let pictureEntries: Set<String> = [
        "avc1", "avc3", "hvc1", "hev1", "dvh1", "dvhe", "dvav", "vp08", "vp09", "av01", "mp4v", "s263", "jpeg", "apch", "apcn", "apcs", "apco", "ap4h", "encv"
    ]
    /// What belongs to a song: title, artist, album, composer, genre, cover, track and disc number, "no gap". The first byte of
    /// some names is no text by itself and reads as U+FFFD.
    private static let songTags: Set<String> = [
        "\u{FFFD}nam", "\u{FFFD}ART", "aART", "\u{FFFD}alb", "\u{FFFD}wrt", "\u{FFFD}gen", "gnre", "covr", "trkn", "disk", "cpil", "pgap"
    ]
    private static let subtitles: Set<String> = ["text", "sbtl", "subt", "clcp"]
    /// An empty EXIF block instead of nothing, for readers that insist.
    private static let emptyExif: [UInt8] = [0, 0, 0, 0, 0x49, 0x49, 0x2a, 0, 8, 0, 0, 0, 0, 0, 0, 0, 0, 0]

    private let b: PhnoBytes
    private var result: [Edit] = []
    private var hasFragments = false
    private var hasPicture = false
    private var hasSound = false
    private var tags: [Box] = []

    init(bytes: PhnoBytes) {
        self.b = bytes
    }

    mutating func edits() throws -> [Edit] {
        let (boxes, tail) = try self.list(0, self.b.count)
        var isPicture = false
        if let brand = boxes.first(where: { $0.name == "ftyp" }) {
            isPicture = PhnoMp4Scrub.pictureBrands.contains(try self.b.name(brand.body))
        }
        self.hasFragments = boxes.contains(where: { $0.name == "moof" })
        for box in boxes {
            if box.name == "gps " {
                // An index of positions logged elsewhere in the file.
                throw Unreadable()
            }
            if !(isPicture ? PhnoMp4Scrub.topOfPicture : PhnoMp4Scrub.top).contains(box.name) {
                try self.blank(box)
            } else if box.name == "meta" {
                try self.pictureItems(box)
            } else if let keep = PhnoMp4Scrub.children[box.name] {
                try self.walk(box, keep: keep)
            }
        }
        // A tail too short for a box: players ignore it.
        try self.zero(tail, self.b.count)
        for box in self.tags {
            if isPicture || self.hasPicture {
                try self.blank(box)
            } else {
                try self.cleanSong(box)
            }
        }
        return isPicture || self.hasPicture || self.hasSound ? self.result : []
    }

    /// Sound without a picture is a song or a voice memo: what names the song stays, the rest goes.
    ///
    /// shortcut: a cover is not looked into, clean it like a photo when covers with a place turn up.
    private mutating func cleanSong(_ tags: Box) throws {
        let (boxes, tail) = try self.list(tags.body, tags.end)
        try self.zero(tail, tags.end)
        for box in boxes {
            guard box.name == "meta", let parts = try self.songParts(box) else {
                try self.blank(box)
                continue
            }
            for part in parts {
                if part.name == "hdlr" {
                    try self.zero(min(part.body + 24, part.end), part.end)
                } else if part.name == "ilst" {
                    let (items, rest) = try self.list(part.body, part.end)
                    try self.zero(rest, part.end)
                    for item in items where !PhnoMp4Scrub.songTags.contains(item.name) {
                        try self.blank(item)
                    }
                } else {
                    try self.blank(part)
                }
            }
        }
    }

    /// Nil when this is not the list music players write.
    private mutating func songParts(_ meta: Box) throws -> [Box]? {
        guard let (parts, tail) = try? self.list(meta.body + 4, meta.end), let handler = parts.first(where: { $0.name == "hdlr" }), let kind = try? self.b.name(handler.body + 8), kind == "mdir" else {
            return nil
        }
        try self.zero(tail, meta.end)
        return parts
    }

    private func list(_ start: Int, _ end: Int) throws -> ([Box], Int) {
        var boxes: [Box] = []
        var at = start
        while at + 8 <= end {
            var size = try self.b.number(at, 4)
            var head = 8
            if size == 0 {
                size = end - at
            } else if size == 1 {
                size = try self.b.number(at + 8, 8)
                head = 16
            }
            guard size >= head, size <= end - at else {
                throw Unreadable()
            }
            boxes.append(Box(name: try self.b.name(at + 4), at: at, body: at + head, end: at + size))
            at += size
        }
        return (boxes, at)
    }

    private func child(_ box: Box, _ name: String) throws -> Box? {
        return try self.list(box.body, box.end).0.first(where: { $0.name == name })
    }

    private func neededChild(_ box: Box, _ name: String) throws -> Box {
        guard let result = try self.child(box, name) else {
            throw Unreadable()
        }
        return result
    }

    private mutating func zero(_ from: Int, _ to: Int) throws {
        self.result.append(contentsOf: try self.b.blanked(from, to))
    }

    private mutating func blank(_ box: Box) throws {
        if box.name != "free" {
            self.result.append(Edit(at: box.at + 4, count: 4, bytes: Array("free".utf8)))
        }
        try self.zero(box.body, box.end)
    }

    private mutating func walk(_ parent: Box, keep: Set<String>) throws {
        let (boxes, tail) = try self.list(parent.body, parent.end)
        for box in boxes {
            if box.name == "gps " {
                throw Unreadable()
            }
            if parent.name == "moov" && box.name == "udta" {
                self.tags.append(box)
                continue
            }
            var isKept = keep.contains(box.name)
            if isKept && box.name == "trak" {
                isKept = try self.keepsTrack(box)
            }
            if !isKept {
                try self.blank(box)
            } else if let inner = PhnoMp4Scrub.children[box.name] {
                try self.walk(box, keep: inner)
            } else {
                try self.cleanFields(box)
            }
        }
        try self.zero(tail, parent.end)
    }

    private mutating func cleanFields(_ box: Box) throws {
        switch box.name {
        case "mvhd", "tkhd", "mdhd":
            // When it was made and last changed.
            let isLong = try self.b.byte(box.body) == 1
            let size = isLong ? 16 : 8
            guard box.body + 4 + size <= box.end else {
                throw Unreadable()
            }
            try self.zero(box.body + 4, box.body + 4 + size)
        case "hdlr":
            // The maker's code and the track's name.
            try self.zero(box.body + 12, box.end)
        case "dref":
            // The samples must be in this file; a path to another one names a disk and a folder.
            for (at, end) in try self.entries(box) {
                let flags = try self.b.byte(at + 11)
                guard flags & 1 == 1 else {
                    throw Unreadable()
                }
                try self.zero(at + 12, end)
            }
        case "stsd":
            // The name of the encoder in a picture entry is often the camera's.
            for (at, end) in try self.entries(box) {
                let name = try self.b.name(at + 4)
                if PhnoMp4Scrub.pictureEntries.contains(name) && at + 82 <= end {
                    try self.zero(at + 50, at + 82)
                }
            }
        default:
            break
        }
    }

    /// Pictures, sound and subtitles stay. Other tracks log places and times (`meta`, `camm`, `gpmd`, `tmcd`), and so do
    /// the subtitles of drones: their samples are blanked.
    private mutating func keepsTrack(_ track: Box) throws -> Bool {
        let media = try self.neededChild(track, "mdia")
        let handler = try self.neededChild(media, "hdlr")
        let kind = try self.b.name(handler.body + 8)
        switch kind {
        case "vide", "pict", "auxv":
            self.hasPicture = true
            return true
        case "soun":
            self.hasSound = true
            return true
        default:
            break
        }
        // Fragments keep their own tables of samples.
        if self.hasFragments {
            throw Unreadable()
        }
        let information = try self.neededChild(media, "minf")
        let chunks = try self.chunks(try self.neededChild(information, "stbl"))
        if PhnoMp4Scrub.subtitles.contains(kind) && !self.isFlightLog(chunks) {
            return true
        }
        for (at, count) in chunks {
            try self.zero(at, try self.b.end(at, count))
        }
        return false
    }

    private func isFlightLog(_ chunks: [(Int, Int)]) -> Bool {
        for (at, count) in chunks.prefix(8) {
            guard at <= self.b.count else {
                continue
            }
            let part = self.b.raw[at ..< at + min(count, 4096, self.b.count - at)]
            let text = String(decoding: part, as: UTF8.self).lowercased()
            if text.contains("gps") || text.contains("latitude") || text.contains("longitude") {
                return true
            }
        }
        return false
    }

    /// Start and end of each entry of a `dref` or `stsd`.
    private func entries(_ box: Box) throws -> [(Int, Int)] {
        var result: [(Int, Int)] = []
        var at = box.body + 8
        let count = try self.b.number(box.body + 4, 4)
        for _ in 0 ..< count {
            let size = try self.b.number(at, 4)
            guard size >= 12, size <= box.end - at else {
                throw Unreadable()
            }
            result.append((at, at + size))
            at += size
        }
        return result
    }

    /// Where a track's samples are: start and length of each chunk.
    private func chunks(_ table: Box) throws -> [(Int, Int)] {
        let sizes: Box
        let bits: Int
        if let box = try self.child(table, "stsz") {
            sizes = box
            bits = 32
        } else {
            sizes = try self.neededChild(table, "stz2")
            bits = Int(try self.b.byte(sizes.body + 7))
        }
        var fixedSize = 0
        if bits == 32 {
            fixedSize = try self.b.number(sizes.body + 4, 4)
        }
        let sampleCount = try self.b.number(sizes.body + 8, 4)

        let offsets: Box
        let offsetSize: Int
        if let box = try self.child(table, "stco") {
            offsets = box
            offsetSize = 4
        } else {
            offsets = try self.neededChild(table, "co64")
            offsetSize = 8
        }
        let chunkCount = try self.b.number(offsets.body + 4, 4)
        let runs = try self.neededChild(table, "stsc")
        let runCount = try self.b.number(runs.body + 4, 4)

        var result: [(Int, Int)] = []
        var sample = 0
        var run = 0
        for chunk in 0 ..< chunkCount {
            while run + 1 < runCount {
                let firstChunk = try self.b.number(runs.body + 8 + (run + 1) * 12, 4)
                if firstChunk > chunk + 1 {
                    break
                }
                run += 1
            }
            var samplesPerChunk = 0
            if runCount > 0 {
                samplesPerChunk = try self.b.number(runs.body + 12 + run * 12, 4)
            }
            let end = sample + min(samplesPerChunk, sampleCount - sample)
            var count = fixedSize * (end - sample)
            if fixedSize == 0 {
                for index in sample ..< end {
                    count += try self.sampleSize(sizes, bits: bits, index: index)
                }
            }
            sample = end
            result.append((try self.b.number(offsets.body + 8 + chunk * offsetSize, offsetSize), count))
        }
        guard sample == sampleCount else {
            // Samples no chunk holds: the tables do not say where they are.
            throw Unreadable()
        }
        return result
    }

    private func sampleSize(_ sizes: Box, bits: Int, index: Int) throws -> Int {
        switch bits {
        case 32, 16, 8:
            return try self.b.number(sizes.body + 12 + index * (bits / 8), bits / 8)
        case 4:
            let pair = Int(try self.b.byte(sizes.body + 12 + index / 2))
            return index % 2 == 0 ? pair >> 4 : pair & 15
        default:
            throw Unreadable()
        }
    }

    /// HEIC and AVIF: the pictures are items; the EXIF and XMP ones are blanked. Rotation and colours are properties of the
    /// picture itself and stay.
    private mutating func pictureItems(_ meta: Box) throws {
        let empty = PhnoMp4Scrub.emptyExif
        let inner = Box(name: meta.name, at: meta.at, body: meta.body + 4, end: meta.end)
        let items = try self.privateItems(try self.neededChild(inner, "iinf"))
        let inlineData = try self.child(inner, "idat")
        for extent in try self.extents(try self.neededChild(inner, "iloc"), of: items) {
            var at = extent.at
            if extent.isInline {
                guard let inlineData else {
                    throw Unreadable()
                }
                at = try self.b.end(inlineData.body, extent.at)
            }
            let end = try self.b.end(at, extent.count)
            let keep = extent.count >= empty.count ? empty : []
            if !self.b.has(at, bytes: keep) {
                self.result.append(Edit(at: at, count: keep.count, bytes: keep))
            }
            try self.zero(at + keep.count, end)
        }
    }

    /// The items of a picture file that are EXIF or XMP.
    private func privateItems(_ box: Box) throws -> Set<Int> {
        let isShort = try self.b.byte(box.body) == 0
        let countSize = isShort ? 2 : 4
        let count = try self.b.number(box.body + 4, countSize)
        var at = box.body + 4 + countSize
        var result = Set<Int>()
        for _ in 0 ..< count {
            let size = try self.b.number(at, 4)
            guard size >= 12, size <= box.end - at else {
                throw Unreadable()
            }
            // Older entries have no type; nothing that writes EXIF uses them.
            let version = try self.b.byte(at + 8)
            if version >= 2 {
                let idSize = version == 2 ? 2 : 4
                let type = try self.b.name(at + 14 + idSize)
                if type == "Exif" || type == "mime" {
                    result.insert(try self.b.number(at + 12, idSize))
                }
            }
            at += size
        }
        return result
    }

    private func extents(_ box: Box, of items: Set<Int>) throws -> [Extent] {
        let version = try self.b.byte(box.body)
        let sizes = try self.b.number(box.body + 4, 2)
        let offsetSize = sizes >> 12
        let lengthSize = (sizes >> 8) & 15
        let baseSize = (sizes >> 4) & 15
        let indexSize = version > 0 ? sizes & 15 : 0
        guard max(offsetSize, lengthSize, baseSize, indexSize) <= 8 else {
            throw Unreadable()
        }
        let idSize = version < 2 ? 2 : 4
        var at = box.body + 6
        func next(_ size: Int) throws -> Int {
            let value = try self.b.number(at, size)
            at += size
            return value
        }
        var result: [Extent] = []
        let itemCount = try next(idSize)
        for _ in 0 ..< itemCount {
            let id = try next(idSize)
            var method = 0
            if version > 0 {
                method = try next(2) & 15
            }
            at += 2
            let base = try next(baseSize)
            let extentCount = try next(2)
            for _ in 0 ..< extentCount {
                at += indexSize
                let offset = try next(offsetSize)
                let length = try next(lengthSize)
                if !items.contains(id) {
                    continue
                }
                // Made from other items, or of unknown length: nothing writes EXIF that way.
                guard method <= 1, length > 0 else {
                    throw Unreadable()
                }
                result.append(Extent(at: try self.b.end(base, offset), count: length, isInline: method == 1))
            }
        }
        return result
    }
}

/// Matroska and WebM. Elements that go become `Void` elements of the same size.
enum PhnoMatroskaScrub {
    private static let segment = 0x18538067
    private static let cluster = 0x1f43b675
    private static let trackType = 0x83
    private static let void = 0xec
    /// Looked into: Segment, Info, Tracks, TrackEntry.
    private static let containers: Set<Int> = [0x18538067, 0x1549a966, 0x1654ae6b, 0xae]
    /// Needed for playing, kept whole. Everything else (Tags, dates, app and file names) is blanked.
    private static let kept: Set<Int> = [
        0x1a45dfa3, 0xec, 0x114d9b74, 0x1c53bb6b, 0x1f43b675, // EBML, Void, SeekHead, Cues, Cluster
        0x2ad7b1, 0x4489, // Info: TimestampScale, Duration
        0xe7, 0xa3, 0xa0, 0xa7, 0xab, 0x5854, // in a Cluster of open length
        0xd7, 0x73c5, 0x83, 0xb9, 0x88, 0x55aa, 0x55ab, 0x55ac, 0x55ad, 0x55ae, 0x55af, 0x9c, 0x6de7, 0x6df8, 0x23e383, 0x234e7a, 0x23314f, 0x55ee, 0x41e4,
        0x22b59c, 0x22b59d, 0x86, 0x63a2, 0xaa, 0x6fab, 0x56aa, 0x56bb, 0xe0, 0xe1, 0xe2, 0x6d80, 0x7446, // TrackEntry
        0x1043a770, 0x1941a469, 0x7ba9, 0x536e // chapters, fonts for subtitles, the title, track names
    ]

    static func edits(_ b: PhnoBytes) throws -> [PhnoMediaScrub.Edit] {
        var edits: [PhnoMediaScrub.Edit] = []
        var hasPicture = false
        var at = 0
        // Elements sit exactly inside one another, so walking into the containers visits everything once.
        while at < b.count {
            let idSize = try b.byte(at).leadingZeroBitCount + 1
            guard idSize <= 4 else {
                throw PhnoMediaScrub.Unreadable()
            }
            let id = try b.number(at, idSize)
            let lengthSize = try b.byte(at + idSize).leadingZeroBitCount + 1
            guard lengthSize <= 8 else {
                throw PhnoMediaScrub.Unreadable()
            }
            let open = (1 << (7 * lengthSize)) - 1
            let length = try b.number(at + idSize, lengthSize)
            let size = length & open
            let body = at + idSize + lengthSize
            if size == open {
                // Live recordings leave the length of these two open.
                guard id == self.segment || id == self.cluster else {
                    throw PhnoMediaScrub.Unreadable()
                }
                at = body
                continue
            }
            let end = try b.end(body, size)
            if self.containers.contains(id) {
                at = body
                continue
            }
            if id == self.trackType {
                let type = try b.number(body, min(size, 8))
                if type == 1 {
                    hasPicture = true
                }
            }
            if !self.kept.contains(id) {
                edits.append(contentsOf: try self.blank(at, end - at))
            } else if id == self.void {
                edits.append(contentsOf: try b.blanked(body, end))
            }
            at = end
        }
        // Sound alone: its tags are the title and the performer.
        return hasPicture ? edits : []
    }

    /// An empty element of the same size.
    private static func blank(_ at: Int, _ count: Int) throws -> [PhnoMediaScrub.Edit] {
        guard count >= 2 else {
            throw PhnoMediaScrub.Unreadable()
        }
        if count < 9 {
            var element = [UInt8](repeating: 0, count: count)
            element[0] = UInt8(self.void)
            element[1] = 0x80 | UInt8(count - 2)
            return [PhnoMediaScrub.Edit(at: at, count: count, bytes: element)]
        }
        var head = [UInt8](repeating: 0, count: 9)
        head[0] = UInt8(self.void)
        head[1] = 1
        for i in 0 ..< 7 {
            head[8 - i] = UInt8(truncatingIfNeeded: (count - 9) >> (8 * i))
        }
        return [
            PhnoMediaScrub.Edit(at: at, count: 9, bytes: head),
            PhnoMediaScrub.Edit(at: at + 9, count: count - 9, bytes: nil)
        ]
    }
}
